# frozen_string_literal: true

require 'rails_helper'

describe ProfilesController do
  let(:attributes) do
    {
      ref_id: :ref_id,
      title: :title,
      description: :description,
      value_overrides: :value_overrides
    }
  end

  let(:current_user) { FactoryBot.create(:user) }
  let(:rbac_allowed?) { true }

  before do
    request.headers['X-RH-IDENTITY'] = current_user.account.identity_header.raw
    allow(StrongerParameters::InvalidValue).to receive(:new) { |value, _| value.to_sym }
    allow(controller).to receive(:rbac_allowed?).and_return(rbac_allowed?)
  end

  context '/security_guides/:id/profiles' do
    describe 'GET index' do
      let(:parent) { FactoryBot.create(:security_guide) }
      let(:extra_params) { { security_guide_id: parent.id } }
      let(:item_count) { 2 }
      let(:items) do
        FactoryBot.create_list(
          :profile,
          item_count,
          value_count: 10,
          security_guide: parent
        ).sort_by(&:id)
      end

      it_behaves_like 'collection', :security_guide
      include_examples 'with metadata', :security_guide
      it_behaves_like 'paginable', :security_guide
      it_behaves_like 'sortable', :security_guide
      it_behaves_like 'searchable', :security_guide
    end

    describe 'GET show' do
      let(:item) { FactoryBot.create(:profile) }
      let(:parent) { item.security_guide }
      let(:extra_params) { { security_guide_id: parent.id, id: item.id } }
      let(:notfound_params) { extra_params.merge(security_guide_id: FactoryBot.create(:security_guide).id) }

      it_behaves_like 'individual', :security_guide
      it_behaves_like 'indexable', :ref_id, :security_guide
    end

    describe 'GET rule_tree' do
      let(:item) { FactoryBot.create(:profile, rule_count: 5) }
      let(:parent) { item.security_guide }

      let(:group_nodes) do
        lambda do |nodes|
          nodes.select { |n| n['type'] == 'rule_group' }.flat_map { |n| [n, *group_nodes.call(n['children'])] }
        end
      end

      it 'calls the rule tree on the model' do
        get :rule_tree, params: { id: item.id, security_guide_id: parent.id, parents: %i[security_guide] }

        expect(response).to have_http_status :ok
        expect(response.parsed_body).not_to be_empty
        expect(group_nodes.call(response.parsed_body)).not_to be_empty
        expect(group_nodes.call(response.parsed_body)).to all(include('title' => be_present))
      end
    end
  end
end
