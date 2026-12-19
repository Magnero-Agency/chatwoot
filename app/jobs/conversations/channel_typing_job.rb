# Magnero: show "typing…" in the contact's own app.
#
# Chatwoot shows an agent's or a bot's typing only in the web widget. This job
# also sends it to WhatsApp through Twilio and to Facebook Messenger. Both apps
# hide the indicator when the reply arrives, or after about 20 seconds.
#
# It is best effort: a failed call is logged and never retried.
class Conversations::ChannelTypingJob < ApplicationJob
  queue_as :high

  TWILIO_TYPING_URL = 'https://messaging.twilio.com/v3/Indicators/Typing.json'.freeze
  # Agents and bots turn typing on again and again while they write. Send at
  # most one indicator per incoming message in this time. It is shorter than
  # the indicator, so a long wait can keep it on.
  THROTTLE = 15.seconds
  # WhatsApp and Messenger let a business answer only within a day.
  REPLY_WINDOW = 24.hours

  # Called when an agent or a bot turns typing on. A private note is for the
  # team only, so the contact never sees typing for it.
  def self.enqueue(conversation, is_private: false)
    return if ActiveModel::Type::Boolean.new.cast(is_private)
    return unless %w[Channel::TwilioSms Channel::FacebookPage].include?(conversation.inbox.channel_type)

    perform_later(conversation.id)
  end

  def perform(conversation_id)
    @conversation = Conversation.find_by(id: conversation_id)
    return if @conversation.nil?

    @channel = @conversation.inbox.channel
    @message = last_incoming_message
    return if @message.nil? || @message.created_at < REPLY_WINDOW.ago

    if twilio_whatsapp?
      send_twilio_typing
    elsif messenger?
      send_messenger_typing
    end
  rescue StandardError => e
    log("#{e.class}: #{e.message}")
  end

  private

  def last_incoming_message
    @conversation.messages.incoming.reorder(created_at: :desc).first
  end

  def twilio_whatsapp?
    @channel.is_a?(Channel::TwilioSms) && @channel.whatsapp?
  end

  # Instagram messages come through a Facebook page too. They are left out.
  def messenger?
    @channel.is_a?(Channel::FacebookPage) &&
      @conversation.additional_attributes['type'] != 'instagram_direct_message'
  end

  # https://www.twilio.com/docs/whatsapp/api/typing-indicators-resource
  # Twilio also marks the message as read.
  def send_twilio_typing
    return unless @message.source_id.to_s.start_with?('SM', 'MM')
    return unless first_in_a_while?

    username, password = @channel.basic_auth_credentials
    response = HTTParty.post(
      TWILIO_TYPING_URL,
      basic_auth: { username: username, password: password },
      headers: { 'Content-Type' => 'application/json' },
      body: { channel: 'WHATSAPP', messageId: @message.source_id }.to_json,
      timeout: 10
    )
    log("Twilio HTTP #{response.code}: #{response.body.to_s.truncate(300)}") unless response.success?
  end

  # https://developers.facebook.com/docs/messenger-platform/send-messages/sender-actions
  def send_messenger_typing
    recipient_id = @conversation.contact_inbox&.source_id
    return if recipient_id.blank?
    return unless first_in_a_while?

    result = Facebook::Messenger::Bot.deliver(
      { recipient: { id: recipient_id }, sender_action: 'typing_on' },
      page_id: @channel.page_id
    )
    error = messenger_error(result)
    log("Messenger: #{error}") if error.present?
  end

  def messenger_error(result)
    JSON.parse(result.to_s)['error']
  rescue JSON::ParserError
    nil
  end

  def first_in_a_while?
    Redis::Alfred.set("MAGNERO::CHANNEL_TYPING::#{@message.id}", 1, nx: true, ex: THROTTLE.to_i)
  end

  def log(text)
    Rails.logger.warn("Conversations::ChannelTypingJob: conversation #{@conversation&.id}: #{text}")
  end
end
