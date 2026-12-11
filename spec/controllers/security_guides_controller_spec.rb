# frozen_string_literal: true

require 'rails_helper'

describe SecurityGuidesController do
  let(:attributes) do
    {
      ref_id: :ref_id,
      title: :title,
      version: :version,
      description: :description,
      os_major_version: :os_major_version
    }
  end

  let(:current_user) { FactoryBot.create(:user) }
  let(:rbac_allowed?) { true }

  before do
    request.headers['X-RH-IDENTITY'] = current_user.account.identity_header.raw
    allow(StrongerParameters::InvalidValue).to receive(:new) { |value, _| value.to_sym }
    allow(controller).to receive(:rbac_allowed?).and_return(rbac_allowed?)
  end

  describe 'GET index' do
    let(:extra_params) { {} }
    let(:item_count) { 2 }
    let(:items) { FactoryBot.create_list(:security_guide, item_count).sort_by(&:id) }

    it_behaves_like 'collection'
    include_examples 'with metadata'
    it_behaves_like 'paginable'
    it_behaves_like 'sortable'
    it_behaves_like 'searchable'
  end

  describe 'GET show' do
    let(:item) { FactoryBot.create(:security_guide) }
    let(:extra_params) { { id: item.id } }

    it_behaves_like 'individual'
  end

  describe 'GET rule_tree' do
    let(:item) { FactoryBot.create(:security_guide, rule_count: 5) }

    let(:group_nodes) do
      lambda do |nodes|
        nodes.select { |n| n['type'] == 'rule_group' }.flat_map { |n| [n, *group_nodes.call(n['children'])] }
      end
    end

    it 'calls the rule tree on the model' do
      get :rule_tree, params: { id: item.id }

      expect(response).to have_http_status :ok
      expect(response.parsed_body).not_to be_empty
      expect(group_nodes.call(response.parsed_body)).not_to be_empty
      expect(group_nodes.call(response.parsed_body)).to all(include('title' => be_present))
    end
  end
end
