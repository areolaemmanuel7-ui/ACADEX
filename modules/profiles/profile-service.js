/* Student profile validation shared by the profile workspace and access gate. */
(function(w){'use strict';
 const requiredFields=[['full_name','Full name'],['username','Username'],['university','Institution'],['faculty','Faculty'],['department','Department'],['course_of_study','Course of study'],['academic_level','Academic level']];
 function missing(profile){return requiredFields.filter(([key])=>!String(profile?.[key]||'').trim()||(key==='username'&&!/^[a-z0-9_]{3,20}$/.test(String(profile?.username||'')))).map(([,label])=>label)}
 function complete(profile){return missing(profile).length===0}
 function normalizeUsername(value){return String(value||'').trim().replace(/^@/,'').toLowerCase()}
 w.ACADEX_PROFILE_SERVICE=Object.freeze({requiredFields,missing,complete,normalizeUsername});
})(window);
