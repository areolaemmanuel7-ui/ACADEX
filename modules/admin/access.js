/* Admin navigation permission resolver. Server-side RLS remains authoritative on admin.html and every admin action. */
(function(w){'use strict';
 async function canAccess(db,user){
  if(!db||!user?.id)return false;
  const [admin,moduleAdmins]=await Promise.all([
   db.from('admin_users').select('role').eq('user_id',user.id).maybeSingle(),
   db.from('acadex_module_admins').select('module_key').eq('user_id',user.id).limit(1)
  ]);
  if(admin.error&&moduleAdmins.error)throw admin.error;
  return (!admin.error&&!!admin.data)||(!moduleAdmins.error&&(moduleAdmins.data||[]).length>0);
 }
 w.ACADEX_ADMIN_ACCESS=Object.freeze({canAccess});
})(window);
