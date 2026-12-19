require 'rails_helper'

# Magnero: see app/jobs/conversations/channel_typing_job.rb
RSpec.describe Conversations::ChannelTypingJob do
  let!(:account) { create(:account) }
  let!(:contact) { create(:contact, account: account) }

  describe '.enqueue' do
    let!(:channel) { create(:channel_twilio_sms, medium: :whatsapp, account: account) }
    let!(:inbox) { create(:inbox, channel: channel, account: account) }
    let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }

    it 'enqueues the job for a Twilio conversation' do
      expect { described_class.enqueue(conversation) }.to have_enqueued_job(described_class).with(conversation.id)
    end

    it 'skips a private note' do
      expect { described_class.enqueue(conversation, is_private: 'true') }.not_to have_enqueued_job(described_class)
    end

    it 'skips a web widget conversation' do
      widget_conversation = create(:conversation, account: account, inbox: create(:inbox, account: account))
      expect { described_class.enqueue(widget_conversation) }.not_to have_enqueued_job(described_class)
    end
  end

  describe '#perform on Twilio WhatsApp' do
    let(:twilio_url) { described_class::TWILIO_TYPING_URL }
    let!(:channel) { create(:channel_twilio_sms, medium: :whatsapp, account: account) }
    let!(:inbox) { create(:inbox, channel: channel, account: account) }
    let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
    let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }
    let!(:message) do
      create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, source_id: "SM#{SecureRandom.hex(16)}")
    end

    before { stub_request(:post, twilio_url).to_return(status: 200, body: '{"success": true}') }

    it 'sends a typing indicator for the last incoming message' do
      described_class.perform_now(conversation.id)

      expect(
        a_request(:post, twilio_url).with(
          body: { channel: 'WHATSAPP', messageId: message.source_id }.to_json,
          basic_auth: [channel.account_sid, channel.auth_token]
        )
      ).to have_been_made.once
    end

    it 'uses the API key when the channel has one' do
      channel.update!(api_key_sid: 'SK123')
      described_class.perform_now(conversation.id)

      expect(a_request(:post, twilio_url).with(basic_auth: ['SK123', channel.auth_token])).to have_been_made.once
    end

    it 'sends one indicator per message in a while' do
      2.times { described_class.perform_now(conversation.id) }

      expect(a_request(:post, twilio_url)).to have_been_made.once
    end

    it 'skips a message older than a day' do
      message.update!(created_at: 25.hours.ago)
      described_class.perform_now(conversation.id)

      expect(a_request(:post, twilio_url)).not_to have_been_made
    end

    it 'skips Twilio SMS' do
      channel.update!(medium: :sms)
      described_class.perform_now(conversation.id)

      expect(a_request(:post, twilio_url)).not_to have_been_made
    end

    it 'logs a Twilio error and does not raise' do
      stub_request(:post, twilio_url).to_return(status: 400, body: '{"code": 20001}')
      allow(Rails.logger).to receive(:warn)

      expect { described_class.perform_now(conversation.id) }.not_to raise_error
      expect(Rails.logger).to have_received(:warn).with(/Twilio HTTP 400/)
    end
  end

  describe '#perform on Messenger' do
    let(:bot) { class_double(Facebook::Messenger::Bot).as_stubbed_const }
    let(:channel) { create(:channel_facebook_page, account: account) }
    let(:inbox) { create(:inbox, channel: channel, account: account) }
    let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox, source_id: 'psid-1') }
    let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }

    before do
      allow(Facebook::Messenger::Subscriptions).to receive(:subscribe).and_return(true)
      allow(bot).to receive(:deliver).and_return({ recipient_id: 'psid-1' }.to_json)
      create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)
    end

    it 'sends typing_on to the contact' do
      described_class.perform_now(conversation.id)

      expect(bot).to have_received(:deliver)
        .with({ recipient: { id: 'psid-1' }, sender_action: 'typing_on' }, page_id: channel.page_id).once
    end

    it 'skips Instagram conversations' do
      conversation.update!(additional_attributes: { 'type' => 'instagram_direct_message' })
      described_class.perform_now(conversation.id)

      expect(bot).not_to have_received(:deliver)
    end
  end

  it 'does nothing for a web widget conversation' do
    conversation = create(:conversation, account: account, inbox: create(:inbox, account: account), contact: contact)
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming)

    expect { described_class.perform_now(conversation.id) }.not_to raise_error
    expect(a_request(:any, /twilio|facebook/)).not_to have_been_made
  end
end
