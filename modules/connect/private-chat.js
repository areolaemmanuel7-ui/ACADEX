/* ACADEX Connect private messaging submodule. */
(function(){
 'use strict';
 window.ACADEXConnectChat={
  create:function(deps){
   let db=null,user=null,activeConversation=null,chatChannel=null;
   const $=deps.$,esc=deps.esc,toast=deps.toast;const setAuth=deps.setAuth;
   const refresh=()=>{db=deps.getDb();user=deps.getUser()};
async function loadConversations(){refresh();const box=$('conversationsList');if(!box)return;const {data,error}=await db.from('connect_conversation_members').select('conversation_id,connect_conversations(id,title,conversation_type)').eq('user_id',user.id);if(error){box.textContent=error.message;return}box.innerHTML=(data||[]).map(r=>r.connect_conversations).filter(Boolean).map(c=>'<button class="btn outline small" data-openconversation="'+c.id+'">'+esc(c.title||'Direct chat')+'</button>').join('')||'<p class="muted">No conversations yet.</p>'}
async function loadConversationMessages(id){refresh();const box=$('chatMessages');if(!box)return;const {data,error}=await db.from('connect_messages').select('id,sender_id,body,message_type,created_at').eq('conversation_id',id).is('deleted_at',null).order('created_at').limit(100);if(error){box.textContent=error.message;return}const msgIds=(data||[]).map(m=>m.id);const at=msgIds.length?await db.from('connect_message_attachments').select('message_id,object_path,bucket_id,original_name,mime_type').in('message_id',msgIds):{data:[]};const att=Object.fromEntries((at.data||[]).map(a=>[a.message_id,a]));const ids=[...new Set((data||[]).map(m=>m.sender_id))];const handles=[...new Set((data||[]).flatMap(m=>(String(m.body||'').match(/@[a-z0-9_]{3,20}/gi)||[]).map(v=>v.slice(1).toLowerCase())))];const pr=ids.length?await db.from('profiles').select('id,full_name,username').in('id',ids):{data:[]};const tagged=handles.length?await db.from('profiles').select('id,full_name,username').in('username',handles):{data:[]};const people=[...new Map([...(pr.data||[]),...(tagged.data||[])].map(p=>[p.id,p])).values()];const names=Object.fromEntries(people.map(p=>[p.id,p.full_name||'Student']));const byHandle=Object.fromEntries(people.filter(p=>p.username).map(p=>[p.username.toLowerCase(),p]));const cards=await Promise.all((data||[]).map(async m=>{let media='';const a=att[m.id];if(a){const s=await db.storage.from(a.bucket_id).createSignedUrl(a.object_path,3600);const url=s.data?.signedUrl;if(url){media=a.mime_type.startsWith('image/')?'<img class="chat-attachment" src="'+esc(url)+'" alt="Shared image">':a.mime_type.startsWith('video/')?'<video class="chat-attachment" controls src="'+esc(url)+'"></video>':'<a class="text-link" href="'+esc(url)+'" target="_blank" rel="noopener">Open '+esc(a.original_name)+'</a>'}}return '<div class="chat-bubble '+(m.sender_id===user.id?'mine':'')+'"><small>'+esc(names[m.sender_id]||'Student')+' · '+new Date(m.created_at).toLocaleTimeString()+'</small><p>'+esc(m.body||'').replace(/@([a-z0-9_]{3,20})/gi,(match,handle)=>{const target=byHandle[handle.toLowerCase()];return target?'<button type="button" class="mention-link" data-startchat="'+target.id+'" data-name="'+esc(target.full_name||target.username)+'">@'+esc(target.username)+'</button>':'<mark>'+match+'</mark>'})+'</p>'+media+'</div>'}));box.innerHTML=cards.join('')||'<p class="muted">No messages yet.</p>';box.scrollTop=box.scrollHeight}
async function openConversation(id){refresh();
 activeConversation=id;
 let host=$('activeChat');
 if(!host){
  const parent=$('moduleContent')||$('workspace');
  if(!parent){toast('The chat area is unavailable. Reopen ACADEX Connect and try again.');return}
  host=document.createElement('section');host.id='activeChat';host.className='content-card connect-panel';parent.prepend(host);
 }
 host.innerHTML='<h4>Conversation</h4><div id="chatMessages" class="chat-messages"></div><form id="chatForm"><textarea name="body" rows="2" placeholder="Message or tag with @name"></textarea><label class="file-label">＋ Attach image/video/audio/PDF<input name="file" type="file" accept="image/jpeg,image/png,image/webp,image/gif,video/mp4,video/webm,audio/webm,audio/ogg,application/pdf"></label><button class="btn gold">Send</button></form>';
 const form=host.querySelector('#chatForm');
 if(!form){toast('The message form could not be created. Please try reopening the chat.');return}
 form.onsubmit=async e=>{e.preventDefault();const fd=new FormData(e.target),body=String(fd.get('body')||'').trim(),file=fd.get('file');if(!body&&!file?.size)return;let path=null,kind='text';if(file?.size){if(file.size>20*1024*1024){toast('Maximum attachment size is 20 MB.');return}const allowed=['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','audio/webm','audio/ogg','application/pdf'];if(!allowed.includes(file.type)){toast('File type is not allowed.');return}kind=file.type.startsWith('image/')?'image':file.type.startsWith('video/')?'video':file.type.startsWith('audio/')?'voice':'file';path=user.id+'/'+id+'/'+crypto.randomUUID()+'-'+file.name.replace(/[^a-zA-Z0-9._-]/g,'_');const up=await db.storage.from('acadex-connect-media').upload(path,file,{contentType:file.type});if(up.error){toast(up.error.message);return}}const {data:msg,error}=await db.from('connect_messages').insert({conversation_id:id,sender_id:user.id,body:body||null,message_type:kind}).select('id').single();if(error){toast(error.message);return}if(file?.size){const {error:ae}=await db.from('connect_message_attachments').insert({message_id:msg.id,owner_id:user.id,object_path:path,original_name:file.name,mime_type:file.type,size_bytes:file.size});if(ae){toast('Message sent; attachment record failed: '+ae.message);return}}await loadConversationMessages(id);e.target.reset()}
 await loadConversationMessages(id);
 if(!host.isConnected)return;
 if(chatChannel)await db.removeChannel(chatChannel);
 chatChannel=db.channel('acadex-conversation-'+id).on('postgres_changes',{event:'INSERT',schema:'public',table:'connect_messages',filter:'conversation_id=eq.'+id},()=>loadConversationMessages(id)).subscribe();
}

async function startDirectChat(otherId,otherName){refresh();if(!user){setAuth('login');return}if(otherId===user.id)return;const {data:conversationId,error}=await db.rpc('acadex_start_direct_chat',{p_other_user_id:otherId,p_title:otherName});if(error){toast(error.message||'Could not start this private conversation.');return}if(!conversationId){toast('ACADEX could not create this conversation. Please try again.');return}await loadConversations();await openConversation(conversationId)}

   return {loadConversations,loadConversationMessages,openConversation,startDirectChat};
  }
 };
})();
