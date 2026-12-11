# frozen_string_literal: true

require 'rails_helper'

describe SecurityGuide do
  subject { FactoryBot.create(:security_guide, os_major_version: os_version) }

  describe '#os_major_version' do
    context 'single digit os_major_version' do
      let(:os_version) { 7 }

      it 'returns correct os_major_version' do
        expect(subject.os_major_version).to eq(os_version)
      end
    end

    context 'double digit os_major_version' do
      let(:os_version) { 15 }

      it 'returns correct os_major_version' do
        expect(subject.os_major_version).to eq(15)
      end
    end
  end

  describe '#rule_tree' do
    let(:os_version) { 8 }

    let(:g1) { FactoryBot.create(:rule_group, security_guide: subject, precedence: 1) }
    let(:g2) { FactoryBot.create(:rule_group, security_guide: subject, ancestry: g1.id, precedence: 2) }

    let(:g3) do
      FactoryBot.create(
        :rule_group,
        security_guide: subject,
        ancestry: [g2.ancestry, g2.id].join('/'),
        precedence: 3
      )
    end

    let(:g4) do
      FactoryBot.create(
        :rule_group,
        security_guide: subject,
        ancestry: [g2.ancestry, g2.id].join('/'),
        precedence: 4
      )
    end

    let(:r1) { FactoryBot.create(:rule, rule_group: g1, security_guide: subject, precedence: 1) }
    let(:r2) { FactoryBot.create(:rule, rule_group: g1, security_guide: subject, precedence: 2) }
    let(:r3) { FactoryBot.create(:rule, rule_group: g2, security_guide: subject, precedence: 3) }
    let(:r4) { FactoryBot.create(:rule, rule_group: g3, security_guide: subject, precedence: 4) }

    it 'returns with a hierarhical structure' do
      g3.id
      result = [
        {
          type: :rule_group,
          id: g1.id,
          title: g1.title,
          children: [
            {
              type: :rule_group,
              id: g2.id,
              title: g2.title,
              children: [
                {
                  type: :rule_group,
                  id: g3.id,
                  title: g3.title,
                  children: [
                    {
                      type: :rule,
                      id: r4.id
                    }
                  ]
                },
                {
                  type: :rule_group,
                  id: g4.id,
                  title: g4.title,
                  children: []
                },
                {
                  type: :rule,
                  id: r3.id
                }
              ]
            },
            {
              type: :rule,
              id: r1.id
            },
            {
              type: :rule,
              id: r2.id
            }
          ]
        }
      ]

      expect(subject.rule_tree).to eq(result)
    end
  end

  describe '.os_versions' do
    let(:versions) { [7, 8, 9] }

    before do
      versions.each do |version|
        FactoryBot.create_list(:security_guide, (1..10).to_a.sample, os_major_version: version)
      end
    end

    subject { described_class.all }

    it 'returns a unique and sorted set of all versions' do
      expect(subject.os_versions).to eq(versions)
    end
  end
end
