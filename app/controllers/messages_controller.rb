class MessagesController < ApplicationController

  before_action :set_chat_group_info, only: %i[index create]

  def index
    @chat_groups = current_user.chat_groups
    @message = Message.new
    @messages = @chat_group.messages
    respond_to do |format|
      format.html
      format.json
    end
  end

  def create
    @message = Message.new(message_params.except(:image))
    return reject_message("メッセージが入力されていません。") unless @message.valid?

    image = ImageUpload.new(message_params[:image]) if message_params[:image].present?
    return reject_message(image.error) if image && !image.process

    if @message.save
      if image
        file_path = "uploads/message/#{@message.id}/#{image.original_filename}"
        Google::StorageWrapper.new.upload_image(image.path, file_path, image.content_type)
        @message.update(image: file_path)
      end
      respond_to do |format|
        format.html { redirect_to chat_group_messages_path(@chat_group) }
        format.json
      end
    else
      reject_message("メッセージを保存できませんでした。")
    end
  end

  private
  def reject_message(error)
    respond_to do |format|
      format.html do
        flash[:alert] = error
        redirect_to chat_group_messages_path(@chat_group)
      end
      format.json { render json: { error: error }, status: :unprocessable_entity }
    end
  end

  def message_params
    params.require(:message).permit(:body, :image).merge(chat_group_id: @chat_group.id, user_id: current_user.id)
  end

  def set_chat_group_info
    @chat_group = current_user.chat_groups.find(params[:chat_group_id])
    @users = @chat_group.users
  end
end
