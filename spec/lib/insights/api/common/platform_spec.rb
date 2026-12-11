# frozen_string_literal: true

require 'rails_helper'

describe Insights::Api::Common::Platform do
  describe '.connection' do
    it 'uses system CAs when no ca_file is given' do
      expect(described_class.connection.ssl[:ca_file]).to be_nil
    end

    it 'uses the given ca_file' do
      ca_file = Faker::File.file_name(dir: '/tmp')
      expect(described_class.connection(ca_file: ca_file).ssl[:ca_file]).to eq(ca_file)
    end
  end
end
