# Magnero: public legal pages (LegalPagesController).
require 'rails_helper'

RSpec.describe 'Legal pages' do
  LegalPagesController::PAGES.each do |slug, page|
    it "serves /#{slug} without sign-in" do
      get "/#{slug}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<html lang=\"#{page[:lang]}\">")
      expect(response.body).to include(page[:title])
      expect(response.body).to include('GRL Teknoloji Ticaret Limited Şirketi')
      expect(response.body).to include("href=\"/#{page[:other]}\"")
      expect(response.headers['Cache-Control']).to include('max-age=3600')
    end
  end

  it 'does not match other paths' do
    expect(Rails.application.routes.recognize_path('/privacy-policy')).not_to include(controller: 'legal_pages')
  rescue ActionController::RoutingError
    # no route at all is fine too
  end
end
