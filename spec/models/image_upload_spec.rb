require 'rails_helper'
require 'support/image_files'

describe ImageUpload do
  include ImageFiles

  def dimensions(upload)
    MiniMagick::Image.open(upload.path).dimensions
  end

  describe '#process' do
    { "jpeg" => "image/jpeg", "png" => "image/png", "gif" => "image/gif", "webp" => "image/webp" }.each do |format, content_type|
      it "accepts #{format} and shrinks it" do
        upload = ImageUpload.new(uploaded_image(format))
        expect(upload.process).to be true
        expect(upload.error).to be_nil
        expect(upload.content_type).to eq content_type
        expect(dimensions(upload)).to eq [100, 67]
      end
    end

    it "detects the type from the content, not the file name" do
      upload = ImageUpload.new(uploaded_image("jpeg", filename: "photo.png"))
      expect(upload.process).to be true
      expect(upload.content_type).to eq "image/jpeg"
      expect(MiniMagick::Image.open(upload.path).type).to eq "JPEG"
    end

    it "keeps every frame of an animated gif" do
      upload = ImageUpload.new(uploaded_image("gif", frames: 3))
      expect(upload.process).to be true
      expect(MiniMagick::Image.open(upload.path).layers.size).to eq 3
    end

    it "rejects other formats even if named as an image" do
      ['<svg xmlns="http://www.w3.org/2000/svg"/>', '%PDF-1.4', 'push graphic-context', 'text'].each do |content|
        upload = ImageUpload.new(uploaded_content(content, filename: "photo.png"))
        expect(upload.process).to be false
        expect(upload.error).to eq "画像はJPEG、PNG、GIF、WebPのみ投稿できます。"
      end
    end

    it "rejects a file over the size limit" do
      file = uploaded_image("png")
      File.truncate(file.path, ImageUpload::MAX_BYTES + 1)
      upload = ImageUpload.new(file)
      expect(upload.process).to be false
      expect(upload.error).to eq "画像は10MBまで投稿できます。"
    end

    it "rejects a small file with too many pixels" do
      upload = ImageUpload.new(png_claiming(5000, 3001))
      expect(upload.process).to be false
      expect(upload.error).to eq "画像の縦横が大きすぎます。"
    end

    it "counts the pixels of every frame" do
      stub_const("ImageUpload::MAX_PIXELS", 300 * 200 * 2)
      expect(ImageUpload.new(uploaded_image("gif", frames: 2)).process).to be true
      expect(ImageUpload.new(uploaded_image("gif", frames: 3)).process).to be false
    end

    it "allows more pixels for jpeg" do
      stub_const("ImageUpload::MAX_PIXELS", 1)
      expect(ImageUpload.new(uploaded_image("jpeg")).process).to be true
      stub_const("ImageUpload::MAX_JPEG_PIXELS", 1)
      expect(ImageUpload.new(uploaded_image("jpeg")).process).to be false
    end

    it "rejects a broken image" do
      upload = ImageUpload.new(uploaded_content("\x89PNG\r\n\x1A\n".b + "broken", filename: "photo.png"))
      expect(upload.process).to be false
      expect(upload.error).to eq "画像を読み込めませんでした。"
    end

    it "rejects a value that is not a file" do
      upload = ImageUpload.new("photo.png")
      expect(upload.process).to be false
      expect(upload.error).to eq "画像を読み込めませんでした。"
    end
  end
end
