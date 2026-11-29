/* ACADEX Connect private messaging submodule — hardened send, realtime and conversation lifecycle. */
(function(){
 'use strict';
 window.ACADEXConnectChat={create:function(deps){
  let db=null,user=null,activeConversation=null,chatChannel=null;
  const $=deps.$,esc=deps.esc,toast=deps.toast,setAuth=deps.setAuth;
  const refresh=()=>{db=deps.getDb();user=deps.getUser()};
  const safeName=v=>String(v||'Student').slice(0,120);
  async function loadConversations(){
   refresh();const box=$('conversationsList');if(!box)return;
   if(!user){box.innerHTML='<p class="muted">Sign in to view your messages.</p>';return}
   box.innerHTML='<p class="muted" role="status">Loading conversations…</p>';
   const {data,error}=await db.from('connect_conversation_members').select('conversation_id,joined_at,connect_conversations(id,title,conversation_type,updated_at)').eq('user_id',user.id).order('joined_at',{ascending:false});
   if(error){box.innerHTML='<p class="connect-error">Inbox unavailable: '+esc(error.message)+'</p>';throw error}
   const rows=(data||[]).map(r=>r.connect_conversations).filter(Boolean);
   box.innerHTML=rows.map(c=>'<button type="button" class="btn outline small connect-conversation-link" data-openconversation="'+esc(c.id)+'"><b>'+esc(c.title||'Direct chat')+'</b><small>'+esc(c.conversation_type||'direct')+' conversation · '+(c.updated_at?esc(new Date(c.updated_at).toLocaleString()):'')+'</small></button>').join('')||'<p class="muted">No conversations yet. Find a student in Discover and tap Message.</p>';
  }
  async function loadConversationMessages(id){
   refresh();const box=$('chatMessages');if(!box||!user)return;
   const {data,error}=await db.from('connect_messages').select('id,sender_id,body,message_type,created_at').eq('conversation_id',id).is('deleted_at',null).order('created_at',{ascending:false}).limit(100);
   if(error){box.innerHTML='<p class="connect-error">Messages could not load: '+esc(error.message)+'</p>';throw error}
   const messages=(data||[]).slice().reverse(),msgIds=messages.map(m=>m.id),at=msgIds.length?await db.from('connect_message_attachments').select('message_id,object_path,bucket_id,original_name,mime_type').in('message_id',msgIds):{data:[],error:null};
   if(at.error)console.warn('Message attachment records unavailable:',at.error.message);
   const att=Object.fromEntries((at.data||[]).map(a=>[a.message_id,a])),ids=[...new Set(messages.map(m=>m.sender_id))],handles=[...new Set(messages.flatMap(m=>(String(m.body||'').match(/@[a-z0-9_]{3,20}/gi)||[]).map(v=>v.slice(1).toLowerCase())))];
   const pr=ids.length?await db.from('profiles').select('id,full_name,username').in('id',ids):{data:[],error:null};if(pr.error)console.warn('Message sender names unavailable:',pr.error.message);
   const tagged=handles.length?await db.from('profiles').select('id,full_name,username').in('username',handles):{data:[],error:null};if(tagged.error)console.warn('Message mention names unavailable:',tagged.error.message);
   const people=[...new Map([...(pr.data||[]),...(tagged.data||[])].map(p=>[p.id,p])).values()],names=Object.fromEntries(people.map(p=>[p.id,p.full_name||p.username||'Student'])),byHandle=Object.fromEntries(people.filter(p=>p.username).map(p=>[p.username.toLowerCase(),p]));
   const cards=await Promise.all(messages.map(async m=>{
    let media='';const a=att[m.id];if(a){const signed=await db.storage.from(a.bucket_id||'acadex-connect-media').createSignedUrl(a.object_path,3600),url=signed.data?.signedUrl;if(signed.error)console.warn('Private attachment could not be signed:',signed.error.message);if(url)media=a.mime_type?.startsWith('image/')?'<img class="chat-attachment" loading="lazy" src="'+esc(url)+'" alt="Shared image">':a.mime_type?.startsWith('video/')?'<video class="chat-attachment" controls preload="metadata" src="'+esc(url)+'"></video>':'<a class="text-link" href="'+esc(url)+'" target="_blank" rel="noopener">Open '+esc(a.original_name||'attachment')+'</a>'}
    const body=esc(m.body||'').replace(/@([a-z0-9_]{3,20})/gi,(match,handle)=>{const target=byHandle[handle.toLowerCase()];return target?'<button type="button" class="mention-link" data-startchat="'+target.id+'" data-name="'+esc(safeName(target.full_name||target.username))+'">@'+esc(target.username)+'</button>':match});
    return '<article class="chat-bubble '+(m.sender_id===user.id?'mine':'')+'"><small>'+esc(names[m.sender_id]||'Student')+' · '+esc(new Date(m.created_at).toLocaleTimeString())+'</small><p>'+body+'</p>'+media+'</article>';
   }));
   box.innerHTML=cards.join('')||'<p class="muted">No messages yet. Send the first message.</p>';box.scrollTop=box.scrollHeight;
  }
  async function openConversation(id){
   refresh();if(!user){setAuth('login');return}if(!id){toast('Choose a conversation first.');return}activeConversation=id;
   const list=$('conversationsList');if(list)list.hidden=true;let host=$('activeChat');
   if(!host){const parent=$('moduleContent')||$('workspace');if(!parent){toast('The chat area is unavailable. Reopen ACADEX Connect and try again.');return}host=document.createElement('section');host.id='activeChat';host.className='content-card connect-panel';parent.prepend(host)}
   host.innerHTML='<div class="connect-chat-head"><h4>Conversation</h4><button type="button" class="btn outline small" id="backToConversations">← All messages</button></div><div id="chatMessages" class="chat-messages" aria-live="polite"></div><form id="chatForm"><textarea name="body" rows="2" inputmode="text" enterkeyhint="send" autocomplete="off" placeholder="Write a message or tag with @username"></textarea><label class="file-label">＋ Attach image/video/audio/PDF<input name="file" type="file" accept="image/jpeg,image/png,image/webp,image/gif,video/mp4,video/webm,audio/webm,audio/ogg,application/pdf"></label><button class="btn gold" type="submit">Send message</button><p class="connect-compose-hint" id="chatSendStatus" role="status"></p></form>';
   const form=host.querySelector('#chatForm');
   form.onsubmit=async e=>{
    e.preventDefault();refresh();const button=form.querySelector('button[type="submit"]'),status=$('chatSendStatus'),fd=new FormData(form),body=String(fd.get('body')||'').trim(),file=fd.get('file');
    if(!body&&!file?.size){form.querySelector('textarea')?.focus();return}if(button){button.disabled=true;button.textContent='Sending…'}if(status)status.textContent='';
    let path=null,messageId=null;
    try{
     let kind='text';if(file?.size){
      if(file.size>20*1024*1024)throw Error('Maximum attachment size is 20 MB.');
      const allowed=['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','audio/webm','audio/ogg','application/pdf'];if(!allowed.includes(file.type))throw Error('This file type is not supported.');
      kind=file.type.startsWith('image/')?'image':file.type.startsWith('video/')?'video':file.type.startsWith('audio/')?'voice':'file';
      path=user.id+'/'+id+'/'+crypto.randomUUID()+'-'+file.name.replace(/[^a-zA-Z0-9._-]/g,'_');
      const up=await db.storage.from('acadex-connect-media').upload(path,file,{contentType:file.type,upsert:false});if(up.error)throw up.error;
     }
     const {data:msg,error}=await db.from('connect_messages').insert({conversation_id:id,sender_id:user.id,body:body||null,message_type:kind}).select('id').single();if(error)throw error;messageId=msg.id;
     if(path){const {error:ae}=await db.from('connect_message_attachments').insert({message_id:messageId,owner_id:user.id,bucket_id:'acadex-connect-media',object_path:path,original_name:file.name,mime_type:file.type,size_bytes:file.size});
      if(ae){await db.storage.from('acadex-connect-media').remove([path]);await db.from('connect_messages').update({body:body||'Attachment could not be delivered. Please try again.',message_type:'text'}).eq('id',messageId).eq('sender_id',user.id);path=null;throw Error('Message was saved as text, but its attachment could not be linked: '+ae.message)}
     }
     form.reset();if(status)status.textContent='Message sent.';await Promise.all([loadConversationMessages(id),loadConversations()]);
    }catch(error){if(path&&!messageId){try{await db.storage.from('acadex-connect-media').remove([path])}catch(cleanupError){console.warn('Failed to clean up orphaned chat upload:',cleanupError)}}if(status)status.textContent=error.message||'Message could not be sent.';toast(error.message||'Message could not be sent.')}
    finally{if(button){button.disabled=false;button.textContent='Send message'}}
   };
   await loadConversationMessages(id);if(!host.isConnected)return;
   if(chatChannel){await db.removeChannel(chatChannel);chatChannel=null}
   chatChannel=db.channel('acadex-conversation-'+id).on('postgres_changes',{event:'INSERT',schema:'public',table:'connect_messages',filter:'conversation_id=eq.'+id},payload=>{if(payload.new?.sender_id!==user?.id)loadConversationMessages(id).catch(e=>console.warn('Realtime message refresh failed:',e.message))}).subscribe(status=>{if(status==='CHANNEL_ERROR'||status==='TIMED_OUT')toast('Live message updates are unavailable. Refresh the conversation to check for new messages.')});
   host.querySelector('#backToConversations')?.addEventListener('click',async()=>{if(chatChannel){await db.removeChannel(chatChannel);chatChannel=null}activeConversation=null;host.innerHTML='';if(list)list.hidden=false;await loadConversations()});
  }
  async function startDirectChat(otherId,otherName){
   refresh();if(!user){setAuth('login');return}if(!otherId||otherId===user.id)return;
   try{const {data:conversationId,error}=await db.rpc('acadex_start_direct_chat',{p_other_user_id:otherId,p_title:safeName(otherName)});if(error)throw error;if(!conversationId)throw Error('ACADEX could not create this conversation. Please try again.');await loadConversations();await openConversation(conversationId)}
   catch(error){toast(error.message||'Could not start this private conversation.');console.error('ACADEX direct chat:',error)}
  }
  return {loadConversations,loadConversationMessages,openConversation,startDirectChat};
 }};
})();
