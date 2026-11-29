/* ACADEX shared core contract. Feature modules depend on this stable bridge, not app.js internals. */
(function(w){'use strict';
 let services=null;
 const core={
  bind(next){if(!next||typeof next.getDb!=='function'||typeof next.getUser!=='function')throw new Error('ACADEX core requires database and user accessors');services=Object.freeze({...next});return core},
  ready(){return !!services},
  get db(){return services?.getDb?.()||null},
  get user(){return services?.getUser?.()||null},
  get profile(){return services?.getProfile?.()||null},
  get currentModule(){return services?.getCurrentModule?.()||null},
  get canAccessAdmin(){return !!services?.getCanAccessAdmin?.()},
  canAccessModule(key){return services?.canAccessModule?!!services.canAccessModule(key):false},
  escape(value){return String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))},
  notify(message,kind){if(services?.notify)return services.notify(message,kind);if(message)console.info('[ACADEX]',message)},
  emit(name,detail={}){w.dispatchEvent(new CustomEvent('acadex:'+name,{detail}))},
  on(name,handler,options){w.addEventListener('acadex:'+name,handler,options);return()=>w.removeEventListener('acadex:'+name,handler,options)}
 };
 w.ACADEX_CORE=core;
})(window);
