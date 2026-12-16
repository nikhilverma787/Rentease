module AuthHelper
  def login_as(user, password: "RentEase@123")
    post "/api/v1/auth/login", params: { email: user.email, password: password }, as: :json
    expect(response).to have_http_status(:ok)
    @csrf_token = response.headers["X-CSRF-Token"]
    @csrf_token
  end

  def auth_headers(extra = {})
    headers = {}
    headers["X-CSRF-Token"] = @csrf_token if @csrf_token.present?
    headers.merge(extra)
  end

  def sample_pdf_upload(filename: "id_proof.pdf")
    file = Tempfile.new([ "test", ".pdf" ])
    file.binmode
    file.write("%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n")
    file.rewind
    Rack::Test::UploadedFile.new(file.path, "application/pdf", true, original_filename: filename)
  end

  def sample_exe_upload(filename: "malware.exe")
    file = Tempfile.new([ "bad", ".exe" ])
    file.binmode
    file.write("MZ\x90\x00\x03\x00\x00\x00")
    file.rewind
    Rack::Test::UploadedFile.new(file.path, "application/octet-stream", true, original_filename: filename)
  end
end

RSpec.configure do |config|
  config.include AuthHelper, type: :request
end
