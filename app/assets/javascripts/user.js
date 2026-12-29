// Turbolinksで画面遷移しても動くように、イベントはdocumentに登録する
$(function() {

// 追加ボタンが押された時に、そのテキストとクラスを変更すると同時にinput要素にuser_idを持たせる
  $(document).on("click", ".chat-group-form .chat-group-user__btn--add", function(){
    var addUserId = this.getAttribute("data-user-id");
    var addUser = $(this).parents('.chat-group-user');
    this.textContent = "削除"
    $(this).removeClass("chat-group-user__btn--add").addClass("chat-group-user__btn--remove");
    var ele = document.createElement("input");
    ele.id = "hidden_id";
    ele.type = "hidden";
    ele.name = "chat_group[user_ids][]";
    ele.style = "border:none";
    ele.value = addUserId;
    addUser.append(ele);
    $("#added_users").append(addUser);
  });

// 削除ボタンが押された時に、そのテキストとクラスを変更すると同時にinput要素を削除する
  $(document).on("click", ".chat-group-form .chat-group-user__btn--remove", function(){
    var removeUser = $(this).parents(".chat-group-user");
    removeUser.remove();
  });

//インクリメンタルサーチ
//JSONで戻ってきた配列に対し、１つずつHTML加工処理
//現在ログインしているユーザーは検索結果に表示させない

  function buildHtml(results) {
    var currentUserId = $("#current_user_id").val();
    $.each(results, function(i, result) {
      if (result.id != currentUserId) {
        var html = $("<div>", { "class": "chat-group-user" });
        var htmlName = $("<div>", { "class": "chat-group-user__name" });
        htmlName.text(result.name);
        var htmlBtn = $("<div>", { "class": "chat-group-user__btn" });
        var htmlBtnAdd = $("<div>", { "class": "chat-group-user__btn--add", text: "追加" });
        htmlBtnAdd.attr('data-user-id', result.id);
        htmlBtn.append(htmlBtnAdd);
        html.append(htmlName, htmlBtn);
        $("#user_info").append(html);
      };
    });
  };

  var preWord = "";
  var request;

  function show_users(word) {
    var currentRequest = $.ajax({
      type: 'GET',
      url: '/users',
      data: { user: { name: word } },
      dataType: 'json'
    });
    request = currentRequest;

    currentRequest.done(function(results) {
      // 入力が進んだ後に届いた古い検索結果は表示しない
      if (request !== currentRequest) return;
      $("#user_info").empty();
      buildHtml(results);
    })
    .fail(function() {
      if (request !== currentRequest) return;
      alert('error');
    });
  };

  function resetSearch() {
    request = null;
    preWord = "";
    $("#user_info").empty();
  }

  $(document).on("turbolinks:load", resetSearch);

  $(document).on("keyup", "#keyword", function() {
    var word = $(this).val().trim().replace(/\s+/g, " ");

    if (word.length === 0) {
      resetSearch();
    } else if (word !== preWord) {
      preWord = word;
      show_users(word);
    }
  });
});
