# Magnero: Google sign-in for Super Admin
# (DeviseOverrides::OmniauthCallbacksController#sign_in_super_admin).
require 'rails_helper'

RSpec.describe 'Super Admin Google sign-in', type: :request do
  def mock_google(email)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: 'google',
      uid: '123545',
      info: { name: 'test', email: email }
    )
  end

  def google_sign_in(email, params = { super_admin: '1' })
    mock_google(email)
    post '/omniauth/google_oauth2', params: params
    get '/omniauth/google_oauth2/callback'
    follow_redirect!
  end

  def super_admin_signed_in?
    get '/super_admin/accounts'
    response.successful?
  end

  around do |example|
    with_modified_env(FRONTEND_URL: 'http://www.example.com', GOOGLE_OAUTH_CLIENT_ID: 'client-id') { example.run }
  end

  it 'signs a super admin in to Super Admin' do
    create(:super_admin, email: 'admin@example.com')

    google_sign_in('admin@example.com')

    expect(response).to redirect_to('/super_admin')
    expect(super_admin_signed_in?).to be(true)
  end

  it 'refuses an account that is not a super admin' do
    create(:user, email: 'agent@example.com')

    google_sign_in('agent@example.com')

    expect(response).to redirect_to('/super_admin/sign_in')
    expect(flash[:error]).to eq(I18n.t('super_admin.login.google_not_allowed'))
    expect(super_admin_signed_in?).to be(false)
  end

  it 'refuses an email without an account' do
    google_sign_in('nobody@example.com')

    expect(response).to redirect_to('/super_admin/sign_in')
    expect(super_admin_signed_in?).to be(false)
  end

  it 'asks for the code when the super admin has two-factor authentication' do
    skip('Skipping since MFA is not configured in this environment') unless Chatwoot.encryption_configured?
    super_admin = create(:super_admin, email: 'admin@example.com')
    super_admin.enable_two_factor!
    super_admin.update!(otp_required_for_login: true)

    google_sign_in('admin@example.com')

    expect(response).to redirect_to('/super_admin/sign_in')
    follow_redirect!
    expect(response.body).to include('super_admin[otp_code]')
    expect(super_admin_signed_in?).to be(false)
  end

  it 'leaves the dashboard Google sign-in as it was' do
    create(:super_admin, email: 'admin@example.com')

    google_sign_in('admin@example.com', {})

    expect(response.location).to start_with('http://www.example.com/app/login?')
    expect(super_admin_signed_in?).to be(false)
  end

  it 'shows the Google button on the login page' do
    get '/super_admin/sign_in'

    expect(response.body).to include(I18n.t('super_admin.login.google'))
  end

  it 'hides the Google button without a Google client' do
    with_modified_env(GOOGLE_OAUTH_CLIENT_ID: nil) { get '/super_admin/sign_in' }

    expect(response.body).not_to include(I18n.t('super_admin.login.google'))
  end
end
