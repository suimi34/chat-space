require 'rails_helper'
require 'support/image_files'

describe MessagesController, type: :controller do
  include ImageFiles

  let(:user) { create(:user) }
  let(:chat_group) { create(:chat_group).tap { |group| group.users << user } }
  let(:other_group) { create(:chat_group) }

  before do
    sign_in user
  end

  describe "GET #index" do

    it "renders the :index template" do
      get :index, params: { chat_group_id: chat_group }
      expect(response).to render_template :index
    end

    it "populates an array of messages" do
      messages = create_list(:message, 5, chat_group_id: chat_group.id)
      get :index, params: { chat_group_id: chat_group }
      expect(assigns(:messages)).to match_array(messages)
    end

    it "populates a variable of message" do
      message = build(:message)
      get :index, params: { chat_group_id: chat_group }
      expect(assigns(:message)).to be_a_new(Message)
    end

    it "populates a variable of chat_group" do
      get :index, params: { chat_group_id: chat_group }
      expect(assigns(:chat_group)).to eq chat_group
    end

    it "populates an array of users" do
      users = chat_group.users
      get :index, params: { chat_group_id: chat_group }
      expect(assigns(:users)).to match_array(users)
    end

    it "populates an array of chat_groups" do
      chat_groups = user.chat_groups
      get :index, params: { chat_group_id: chat_group }
      expect(assigns(:chat_groups)).to match_array(chat_groups)
    end

    context "with views" do
      render_views

      it "limits the file picker to the accepted image types" do
        get :index, params: { chat_group_id: chat_group }
        expect(response.body).to include 'accept="image/jpeg,image/png,image/gif,image/webp"'
      end
    end

    it "rejects a group the user does not belong to" do
      %i[html json].each do |format|
        expect {
          get :index, params: { chat_group_id: other_group }, format: format
        }.to raise_error ActiveRecord::RecordNotFound
      end
    end
  end

  describe "POST #create" do

    it "creates new message in database" do
      message = build(:message, chat_group_id: chat_group.id, user_id: user.id)
      expect {
        post :create,  params: {chat_group_id: chat_group.id, message: { body: message.body } }
      }.to change(Message, :count).by(1)
    end

    it "rejects a group the user does not belong to" do
      count = Message.count
      expect {
        post :create, params: { chat_group_id: other_group.id, message: { body: 'intrusion' } }
      }.to raise_error ActiveRecord::RecordNotFound
      expect(Message.count).to eq count
    end

    it "redirects to chat_group_messages_path" do
      message = build(:message, chat_group_id: chat_group.id, user_id: user.id)
      post :create,  params: {chat_group_id: chat_group.id, message: { body: message.body } }
      expect(response).to redirect_to chat_group_messages_path(chat_group)
    end

    it "appears an alert message if input is invalid" do
      message = build(:message, :as_invalid_input)
      post :create,  params: {chat_group_id: chat_group.id, message: { body: message.body } }
      expect(flash[:alert]).to eq("メッセージが入力されていません。")
    end

    it "fails to save" do
      message = build(:message, :as_invalid_input)
      post :create,  params: {chat_group_id: chat_group.id, message: { body: message.body } }
      expect(response).to redirect_to chat_group_messages_path(chat_group)
    end

    context "with an image" do
      let(:storage) { instance_double(Google::StorageWrapper, upload_image: true) }

      before { allow(Google::StorageWrapper).to receive(:new).and_return(storage) }

      def post_image(image, body: "hello", format: :html)
        post :create, params: { chat_group_id: chat_group.id, message: { body: body, image: image } }, format: format
      end

      it "uploads the image and saves its path" do
        expect { post_image(uploaded_image("png")) }.to change(Message, :count).by(1)
        path = "uploads/message/#{Message.last.id}/photo.png"
        expect(Message.last.image).to eq path
        expect(storage).to have_received(:upload_image).with(anything, path, "image/png")
      end

      it "saves nothing and shows the reason if the image is rejected" do
        expect { post_image(uploaded_content("text", filename: "photo.png")) }.not_to change(Message, :count)
        expect(storage).not_to have_received(:upload_image)
        expect(response).to redirect_to chat_group_messages_path(chat_group)
        expect(flash[:alert]).to eq "画像はJPEG、PNG、GIF、WebPのみ投稿できます。"
      end

      it "returns the reason as json" do
        post_image(uploaded_content("text", filename: "photo.png"), format: :json)
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq "画像はJPEG、PNG、GIF、WebPのみ投稿できます。"
      end
    end
  end
end
