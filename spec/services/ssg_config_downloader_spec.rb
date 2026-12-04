# frozen_string_literal: true

require 'rails_helper'

describe SsgConfigDownloader do
  let(:tmp_dir) { Dir.mktmpdir }
  let(:ds_path) { File.join(tmp_dir, 'supported_ssg.yaml') }
  let(:ds_fallback_path) { File.join(tmp_dir, 'supported_ssg.default.yaml') }
  let(:at_path) { File.join(tmp_dir, 'ssg-ansible-tasks.yaml') }
  let(:at_fallback_path) { File.join(tmp_dir, 'ssg-ansible-tasks.default.yaml') }
  let(:fallback_content) { Faker::Lorem.sentence }
  let(:downloaded_content) { Faker::Lorem.sentence }

  before do
    stub_const('SsgConfigDownloader::DS_FILE_PATH', ds_path)
    stub_const('SsgConfigDownloader::DS_FALLBACK_PATH', ds_fallback_path)
    stub_const('SsgConfigDownloader::AT_FILE_PATH', at_path)
    stub_const('SsgConfigDownloader::AT_FALLBACK_PATH', at_fallback_path)
    File.write(ds_fallback_path, fallback_content)
    File.write(at_fallback_path, fallback_content)
    allow(Rails.logger).to receive(:audit_success)
    allow(Rails.logger).to receive(:audit_fail)
  end

  after { FileUtils.remove_entry(tmp_dir) }

  describe '.ssg_ds' do
    it 'reads the fallback file when no downloaded file exists' do
      expect(described_class.ssg_ds).to eq(fallback_content)
    end

    it 'reads the downloaded file when it exists' do
      File.write(ds_path, downloaded_content)

      expect(described_class.ssg_ds).to eq(downloaded_content)
    end
  end

  describe '.ssg_ansible_tasks' do
    it 'reads the fallback file when no downloaded file exists' do
      expect(described_class.ssg_ansible_tasks).to eq(fallback_content)
    end

    it 'reads the downloaded file when it exists' do
      File.write(at_path, downloaded_content)

      expect(described_class.ssg_ansible_tasks).to eq(downloaded_content)
    end
  end

  describe '.update_ssg_ds' do
    it 'writes the downloaded content to the datastream file' do
      allow(SafeDownloader).to receive(:download).and_return(StringIO.new(downloaded_content))

      described_class.update_ssg_ds

      expect(File.read(ds_path)).to eq(downloaded_content)
    end

    it 'leaves the datastream file untouched when the download fails' do
      allow(SafeDownloader).to receive(:download).and_raise(SafeDownloader::DownloadError)

      described_class.update_ssg_ds

      expect(File).not_to exist(ds_path)
    end
  end

  describe '.update_ssg_ansible_tasks' do
    it 'writes the downloaded content to the ansible tasks file' do
      allow(SafeDownloader).to receive(:download).and_return(StringIO.new(downloaded_content))

      described_class.update_ssg_ansible_tasks

      expect(File.read(at_path)).to eq(downloaded_content)
    end

    it 'leaves the ansible tasks file untouched when the download fails' do
      allow(SafeDownloader).to receive(:download).and_raise(SafeDownloader::DownloadError)

      described_class.update_ssg_ansible_tasks

      expect(File).not_to exist(at_path)
    end
  end
end
