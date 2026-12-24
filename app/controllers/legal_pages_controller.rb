# Magnero: public legal pages for Magnero Chat: privacy policy, terms of
# service and data deletion instructions, in English and Turkish. Meta App
# Review needs them on the app's own domain. The texts are in
# app/views/legal_pages; the route is in config/routes.rb.
class LegalPagesController < ActionController::Base
  # slug => language, page title and the slug of the same page in the other language
  PAGES = {
    'privacy' => { lang: 'en', title: 'Privacy Policy', other: 'gizlilik' },
    'terms' => { lang: 'en', title: 'Terms of Service', other: 'kullanim-kosullari' },
    'data-deletion' => { lang: 'en', title: 'Data Deletion', other: 'veri-silme' },
    'gizlilik' => { lang: 'tr', title: 'Gizlilik Politikası', other: 'privacy' },
    'kullanim-kosullari' => { lang: 'tr', title: 'Kullanım Koşulları', other: 'terms' },
    'veri-silme' => { lang: 'tr', title: 'Veri Silme', other: 'data-deletion' }
  }.freeze

  layout 'legal'

  def show
    @slug = params[:page]
    @page = PAGES.fetch(@slug)
    # Short cache, so an edit reaches readers within the hour. Files in public/
    # would be cached for a year.
    expires_in 1.hour, public: true
    render @slug.underscore
  end
end
