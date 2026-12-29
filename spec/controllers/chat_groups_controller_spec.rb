require 'rails_helper'

describe ChatGroupsController, type: :controller do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:own_group) { create(:chat_group, name: 'own group').tap { |group| group.users << user } }
  let(:other_group) { create(:chat_group, name: 'other group') }

  before { sign_in user }

  describe "GET #index" do
    it "lists only groups the user belongs to" do
      own_group
      other_group
      get :index
      expect(assigns(:chat_groups)).to eq [own_group]
    end
  end

  describe "POST #create" do
    it "creates a group with the selected members" do
      post :create, params: { chat_group: { name: 'new group', user_ids: [user.id, other_user.id] } }
      group = ChatGroup.find_by!(name: 'new group')
      expect(group.users).to match_array [user, other_user]
      expect(response).to redirect_to chat_group_messages_path(group)
    end

    it "always includes the creator" do
      post :create, params: { chat_group: { name: 'new group', user_ids: [other_user.id] } }
      expect(ChatGroup.find_by!(name: 'new group').users).to match_array [user, other_user]
    end

    it "does not create a group without a name" do
      expect {
        post :create, params: { chat_group: { name: '', user_ids: [user.id] } }
      }.not_to change(ChatGroup, :count)
      expect(response).to render_template :new
    end
  end

  describe "GET #edit" do
    it "shows a group the user belongs to" do
      get :edit, params: { id: own_group }
      expect(response).to render_template :edit
    end

    it "rejects a group the user does not belong to" do
      expect { get :edit, params: { id: other_group } }.to raise_error ActiveRecord::RecordNotFound
    end
  end

  describe "PATCH #update" do
    it "updates the name and members of a group the user belongs to" do
      patch :update, params: { id: own_group, chat_group: { name: 'renamed', user_ids: [user.id, other_user.id] } }
      expect(own_group.reload.name).to eq 'renamed'
      expect(own_group.users).to match_array [user, other_user]
    end

    it "rejects a group the user does not belong to" do
      members = other_group.users.to_a
      expect {
        patch :update, params: { id: other_group, chat_group: { name: 'hijacked', user_ids: [user.id] } }
      }.to raise_error ActiveRecord::RecordNotFound
      expect(other_group.reload.name).to eq 'other group'
      expect(other_group.users).to match_array members
    end
  end
end
