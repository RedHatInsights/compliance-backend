# frozen_string_literal: true

require 'rails_helper'

RSpec.describe KesselUtils, type: :service do
  let(:user) { create(:user) }
  let(:auth) { double('oauth_credentials') }
  let(:workspace_id) { "default-workspace-#{user.org_id}" }
  let(:cache_key) { "#{described_class::WORKSPACE_CACHE_PREFIX}/#{user.org_id}" }
  let(:identity_header) { user.account.identity_header.raw }

  before do
    allow(described_class).to receive(:oauth2_auth_request).with(auth).and_return(auth)
  end

  it 'uses an expiring Rails cache entry scoped to organization' do
    expect(Rails.cache).to receive(:fetch)
      .with(cache_key, expires_in: described_class::WORKSPACE_CACHE_EXPIRY)
      .and_yield
    expect(described_class).to receive(:fetch_default_workspace).with(
      Settings.v2_endpoints.rbac.service.url,
      user.org_id,
      auth: auth,
      http_client: an_instance_of(Net::HTTP)
    ).and_return(double('workspace', id: workspace_id))

    expect(described_class.get_default_workspace_id(auth, identity_header)).to eq(workspace_id)
  end

  it 'returns cached workspace ID without querying Kessel' do
    expect(Rails.cache).to receive(:fetch)
      .with(cache_key, expires_in: described_class::WORKSPACE_CACHE_EXPIRY)
      .and_return(workspace_id)
    expect(described_class).not_to receive(:fetch_default_workspace)

    expect(described_class.get_default_workspace_id(auth, identity_header)).to eq(workspace_id)
  end

  describe 'HTTP client' do
    let(:workspace) { double('workspace', id: workspace_id) }

    before do
      allow(Rails.cache).to receive(:fetch).and_yield
      allow(described_class).to receive(:fetch_default_workspace).and_return(workspace)
    end

    context 'with an https endpoint and a CA certificate' do
      let(:ca_file) { Faker::File.file_name(dir: '/tmp') }
      let(:endpoint) do
        Struct.new(:url, :ca_certificate).new("https://#{Faker::Internet.domain_name}:8443", ca_file)
      end

      before { allow(Settings.v2_endpoints.rbac).to receive(:service).and_return(endpoint) }

      it 'builds an SSL client using the CA certificate' do
        described_class.get_default_workspace_id(auth, identity_header)

        expect(described_class).to have_received(:fetch_default_workspace) do |_url, _org, http_client:, **|
          expect(http_client).to have_attributes(use_ssl?: true, ca_file: ca_file, port: 8443)
        end
      end
    end

    context 'with an http endpoint and no CA certificate' do
      it 'builds a plain client using system CAs' do
        described_class.get_default_workspace_id(auth, identity_header)

        expect(described_class).to have_received(:fetch_default_workspace) do |_url, _org, http_client:, **|
          expect(http_client).to have_attributes(use_ssl?: false, ca_file: nil)
        end
      end
    end
  end
end
