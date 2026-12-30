(function dartProgram(){function copyProperties(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
b[q]=a[q]}}function mixinPropertiesHard(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
if(!b.hasOwnProperty(q)){b[q]=a[q]}}}function mixinPropertiesEasy(a,b){Object.assign(b,a)}var z=function(){var s=function(){}
s.prototype={p:{}}
var r=new s()
if(!(Object.getPrototypeOf(r)&&Object.getPrototypeOf(r).p===s.prototype.p))return false
try{if(typeof navigator!="undefined"&&typeof navigator.userAgent=="string"&&navigator.userAgent.indexOf("Chrome/")>=0)return true
if(typeof version=="function"&&version.length==0){var q=version()
if(/^\d+\.\d+\.\d+\.\d+$/.test(q))return true}}catch(p){}return false}()
function inherit(a,b){a.prototype.constructor=a
a.prototype["$i"+a.name]=a
if(b!=null){if(z){Object.setPrototypeOf(a.prototype,b.prototype)
return}var s=Object.create(b.prototype)
copyProperties(a.prototype,s)
a.prototype=s}}function inheritMany(a,b){for(var s=0;s<b.length;s++){inherit(b[s],a)}}function mixinEasy(a,b){mixinPropertiesEasy(b.prototype,a.prototype)
a.prototype.constructor=a}function mixinHard(a,b){mixinPropertiesHard(b.prototype,a.prototype)
a.prototype.constructor=a}function lazy(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){a[b]=d()}a[c]=function(){return this[b]}
return a[b]}}function lazyFinal(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){var r=d()
if(a[b]!==s){A.t8(b)}a[b]=r}var q=a[b]
a[c]=function(){return q}
return q}}function makeConstList(a,b){if(b!=null)A.f(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var s=0;s<a.length;++s){convertToFastObject(a[s])}}var y=0
function instanceTearOffGetter(a,b){var s=null
return a?function(c){if(s===null)s=A.lD(b)
return new s(c,this)}:function(){if(s===null)s=A.lD(b)
return new s(this,null)}}function staticTearOffGetter(a){var s=null
return function(){if(s===null)s=A.lD(a).prototype
return s}}var x=0
function tearOffParameters(a,b,c,d,e,f,g,h,i,j){if(typeof h=="number"){h+=x}return{co:a,iS:b,iI:c,rC:d,dV:e,cs:f,fs:g,fT:h,aI:i||0,nDA:j}}function installStaticTearOff(a,b,c,d,e,f,g,h){var s=tearOffParameters(a,true,false,c,d,e,f,g,h,false)
var r=staticTearOffGetter(s)
a[b]=r}function installInstanceTearOff(a,b,c,d,e,f,g,h,i,j){c=!!c
var s=tearOffParameters(a,false,c,d,e,f,g,h,i,!!j)
var r=instanceTearOffGetter(c,s)
a[b]=r}function setOrUpdateInterceptorsByTag(a){var s=v.interceptorsByTag
if(!s){v.interceptorsByTag=a
return}copyProperties(a,s)}function setOrUpdateLeafTags(a){var s=v.leafTags
if(!s){v.leafTags=a
return}copyProperties(a,s)}function updateTypes(a){var s=v.types
var r=s.length
s.push.apply(s,a)
return r}function updateHolder(a,b){copyProperties(b,a)
return a}var hunkHelpers=function(){var s=function(a,b,c,d,e){return function(f,g,h,i){return installInstanceTearOff(f,g,a,b,c,d,[h],i,e,false)}},r=function(a,b,c,d){return function(e,f,g,h){return installStaticTearOff(e,f,a,b,c,[g],h,d)}}
return{inherit:inherit,inheritMany:inheritMany,mixin:mixinEasy,mixinHard:mixinHard,installStaticTearOff:installStaticTearOff,installInstanceTearOff:installInstanceTearOff,_instance_0u:s(0,0,null,["$0"],0),_instance_1u:s(0,1,null,["$1"],0),_instance_2u:s(0,2,null,["$2"],0),_instance_0i:s(1,0,null,["$0"],0),_instance_1i:s(1,1,null,["$1"],0),_instance_2i:s(1,2,null,["$2"],0),_static_0:r(0,null,["$0"],0),_static_1:r(1,null,["$1"],0),_static_2:r(2,null,["$2"],0),makeConstList:makeConstList,lazy:lazy,lazyFinal:lazyFinal,updateHolder:updateHolder,convertToFastObject:convertToFastObject,updateTypes:updateTypes,setOrUpdateInterceptorsByTag:setOrUpdateInterceptorsByTag,setOrUpdateLeafTags:setOrUpdateLeafTags}}()
function initializeDeferredHunk(a){x=v.types.length
a(hunkHelpers,v,w,$)}var J={
lI(a,b,c,d){return{i:a,p:b,e:c,x:d}},
lF(a){var s,r,q,p,o,n=a[v.dispatchPropertyName]
if(n==null)if($.lG==null){A.rO()
n=a[v.dispatchPropertyName]}if(n!=null){s=n.p
if(!1===s)return n.i
if(!0===s)return a
r=Object.getPrototypeOf(a)
if(s===r)return n.i
if(n.e===r)throw A.i(A.mQ("Return interceptor for "+A.j(s(a,n))))}q=a.constructor
if(q==null)p=null
else{o=$.k7
if(o==null)o=$.k7=v.getIsolateTag("_$dart_js")
p=q[o]}if(p!=null)return p
p=A.rT(a)
if(p!=null)return p
if(typeof a=="function")return B.N
s=Object.getPrototypeOf(a)
if(s==null)return B.v
if(s===Object.prototype)return B.v
if(typeof q=="function"){o=$.k7
if(o==null)o=$.k7=v.getIsolateTag("_$dart_js")
Object.defineProperty(q,o,{value:B.p,enumerable:false,writable:true,configurable:true})
return B.p}return B.p},
oR(a,b){if(a<0||a>4294967295)throw A.i(A.ah(a,0,4294967295,"length",null))
return J.oS(new Array(a),b)},
mj(a,b){if(a<0)throw A.i(A.bT("Length must be a non-negative integer: "+a,null))
return A.f(new Array(a),b.i("D<0>"))},
oS(a,b){var s=A.f(a,b.i("D<0>"))
s.$flags=1
return s},
oT(a,b){var s=t.e8
return J.o5(s.a(a),s.a(b))},
mk(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
oU(a,b){var s,r
for(s=a.length;b<s;){r=a.charCodeAt(b)
if(r!==32&&r!==13&&!J.mk(r))break;++b}return b},
oV(a,b){var s,r,q
for(s=a.length;b>0;b=r){r=b-1
if(!(r<s))return A.a(a,r)
q=a.charCodeAt(r)
if(q!==32&&q!==13&&!J.mk(q))break}return b},
bO(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.ck.prototype
return J.dG.prototype}if(typeof a=="string")return J.b3.prototype
if(a==null)return J.cl.prototype
if(typeof a=="boolean")return J.dF.prototype
if(Array.isArray(a))return J.D.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aG.prototype
if(typeof a=="symbol")return J.cn.prototype
if(typeof a=="bigint")return J.cm.prototype
return a}if(a instanceof A.k)return a
return J.lF(a)},
V(a){if(typeof a=="string")return J.b3.prototype
if(a==null)return a
if(Array.isArray(a))return J.D.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aG.prototype
if(typeof a=="symbol")return J.cn.prototype
if(typeof a=="bigint")return J.cm.prototype
return a}if(a instanceof A.k)return a
return J.lF(a)},
ab(a){if(a==null)return a
if(Array.isArray(a))return J.D.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aG.prototype
if(typeof a=="symbol")return J.cn.prototype
if(typeof a=="bigint")return J.cm.prototype
return a}if(a instanceof A.k)return a
return J.lF(a)},
rI(a){if(typeof a=="number")return J.bX.prototype
if(typeof a=="string")return J.b3.prototype
if(a==null)return a
if(!(a instanceof A.k))return J.bE.prototype
return a},
cd(a){if(typeof a=="string")return J.b3.prototype
if(a==null)return a
if(!(a instanceof A.k))return J.bE.prototype
return a},
M(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.bO(a).ai(a,b)},
bf(a,b){if(typeof b==="number")if(Array.isArray(a)||typeof a=="string"||A.rR(a,a[v.dispatchPropertyName]))if(b>>>0===b&&b<a.length)return a[b]
return J.V(a).j(a,b)},
o3(a,b){return J.ab(a).m(a,b)},
o4(a,b){return J.ab(a).C(a,b)},
kU(a,b){return J.cd(a).a8(a,b)},
dm(a,b){return J.ab(a).v(a,b)},
o5(a,b){return J.rI(a).P(a,b)},
lO(a,b){return J.V(a).h(a,b)},
lP(a,b){return J.ab(a).Z(a,b)},
o6(a,b){return J.cd(a).aa(a,b)},
o7(a,b,c,d){return J.ab(a).V(a,b,c,d)},
aT(a){return J.bO(a).gM(a)},
dn(a){return J.V(a).gJ(a)},
ap(a){return J.V(a).gS(a)},
E(a){return J.ab(a).gu(a)},
a0(a){return J.V(a).gn(a)},
o8(a){return J.bO(a).gT(a)},
o9(a,b){return J.V(a).br(a,b)},
oa(a,b){return J.V(a).b1(a,b)},
a6(a,b,c){return J.ab(a).ac(a,b,c)},
lQ(a,b){return J.cd(a).a3(a,b)},
lR(a,b){return J.cd(a).B(a,b)},
lS(a,b){return J.cd(a).H(a,b)},
lT(a,b,c){return J.cd(a).L(a,b,c)},
p(a){return J.bO(a).t(a)},
ob(a){return J.cd(a).k(a)},
bR(a,b){return J.ab(a).X(a,b)},
oc(a,b){return J.ab(a).cs(a,b)},
dC:function dC(){},
dF:function dF(){},
cl:function cl(){},
Z:function Z(){},
bh:function bh(){},
dT:function dT(){},
bE:function bE(){},
aG:function aG(){},
cm:function cm(){},
cn:function cn(){},
D:function D(a){this.$ti=a},
dE:function dE(){},
fl:function fl(a){this.$ti=a},
bs:function bs(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
bX:function bX(){},
ck:function ck(){},
dG:function dG(){},
b3:function b3(){}},A={l5:function l5(){},
mn(a){return new A.cq("Field '"+a+"' has been assigned during initialization.")},
mc(a){return new A.bu(a)},
bk(a,b){a=a+b&536870911
a=a+((a&524287)<<10)&536870911
return a^a>>>6},
lq(a){a=a+((a&67108863)<<3)&536870911
a^=a>>>11
return a+((a&16383)<<15)&536870911},
bM(a,b,c){return a},
lH(a){var s,r
for(s=$.aE.length,r=0;r<s;++r)if(a===$.aE[r])return!0
return!1},
lp(a,b,c,d){A.cF(b,"start")
if(c!=null){A.cF(c,"end")
if(b>c)A.aZ(A.ah(b,0,c,"start",null))}return new A.bD(a,b,c,d.i("bD<0>"))},
lb(a,b,c,d){if(t.gw.b(a))return new A.b1(a,b,c.i("@<0>").A(d).i("b1<1,2>"))
return new A.b6(a,b,c.i("@<0>").A(d).i("b6<1,2>"))},
dD(){return new A.c0("No element")},
oP(){return new A.c0("Too many elements")},
cq:function cq(a){this.a=a},
bu:function bu(a){this.a=a},
jG:function jG(){},
v:function v(){},
w:function w(){},
bD:function bD(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
am:function am(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
b6:function b6(a,b,c){this.a=a
this.b=b
this.$ti=c},
b1:function b1(a,b,c){this.a=a
this.b=b
this.$ti=c},
cs:function cs(a,b,c){var _=this
_.a=null
_.b=a
_.c=b
_.$ti=c},
C:function C(a,b,c){this.a=a
this.b=b
this.$ti=c},
u:function u(a,b,c){this.a=a
this.b=b
this.$ti=c},
bF:function bF(a,b,c){this.a=a
this.b=b
this.$ti=c},
jM:function jM(a,b,c){this.a=a
this.b=b
this.$ti=c},
cK:function cK(a,b,c){this.a=a
this.b=b
this.$ti=c},
jH:function jH(a,b,c){this.a=a
this.b=b
this.$ti=c},
cI:function cI(a,b,c){this.a=a
this.b=b
this.$ti=c},
bG:function bG(a,b){this.a=a
this.$ti=b},
cN:function cN(a,b){this.a=a
this.$ti=b},
W:function W(){},
bl:function bl(){},
c1:function c1(){},
eh:function eh(a){this.a=a},
cr:function cr(a,b){this.a=a
this.$ti=b},
md(){throw A.i(A.aH("Cannot modify constant Set"))},
nA(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
rR(a,b){var s
if(b!=null){s=b.x
if(s!=null)return s}return t.aU.b(a)},
j(a){var s
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
s=J.p(a)
return s},
cy(a){var s,r=$.mr
if(r==null)r=$.mr=Symbol("identityHashCode")
s=a[r]
if(s==null){s=Math.random()*0x3fffffff|0
a[r]=s}return s},
fx(a,b){var s,r=/^\s*[+-]?((0x[a-f0-9]+)|(\d+)|([a-z0-9]+))\s*$/i.exec(a)
if(r==null)return null
if(3>=r.length)return A.a(r,3)
s=r[3]
if(s!=null)return parseInt(a,10)
if(r[2]!=null)return parseInt(a,16)
return null},
lc(a){var s,r
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
s=parseFloat(a)
if(isNaN(s)){r=B.a.k(a)
if(r==="NaN"||r==="+NaN"||r==="-NaN")return s
return null}return s},
dU(a){var s,r,q,p
if(a instanceof A.k)return A.aD(A.aK(a),null)
s=J.bO(a)
if(s===B.M||s===B.O||t.ak.b(a)){r=B.r(a)
if(r!=="Object"&&r!=="")return r
q=a.constructor
if(typeof q=="function"){p=q.name
if(typeof p=="string"&&p!=="Object"&&p!=="")return p}}return A.aD(A.aK(a),null)},
ms(a){var s,r,q
if(a==null||typeof a=="number"||A.ko(a))return J.p(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.bg)return a.t(0)
if(a instanceof A.aB)return a.c6(!0)
s=$.nY()
for(r=0;r<1;++r){q=s[r].dK(a)
if(q!=null)return q}return"Instance of '"+A.dU(a)+"'"},
oX(){return Date.now()},
p3(){var s,r
if($.fy!==0)return
$.fy=1000
if(typeof window=="undefined")return
s=window
if(s==null)return
if(!!s.dartUseDateNowForTicks)return
r=s.performance
if(r==null)return
if(typeof r.now!="function")return
$.fy=1e6
$.dV=new A.fw(r)},
mq(a){var s,r,q,p,o=a.length
if(o<=500)return String.fromCharCode.apply(null,a)
for(s="",r=0;r<o;r=q){q=r+500
p=q<o?q:o
s+=String.fromCharCode.apply(null,a.slice(r,p))}return s},
p5(a){var s,r,q,p=A.f([],t.Y)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.z)(a),++r){q=a[r]
if(!A.er(q))throw A.i(A.dh(q))
if(q<=65535)B.b.m(p,q)
else if(q<=1114111){B.b.m(p,55296+(B.d.bl(q-65536,10)&1023))
B.b.m(p,56320+(q&1023))}else throw A.i(A.dh(q))}return A.mq(p)},
p4(a){var s,r,q
for(s=a.length,r=0;r<s;++r){q=a[r]
if(!A.er(q))throw A.i(A.dh(q))
if(q<0)throw A.i(A.dh(q))
if(q>65535)return A.p5(a)}return A.mq(a)},
a1(a){var s
if(0<=a){if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){s=a-65536
return String.fromCharCode((B.d.bl(s,10)|55296)>>>0,s&1023|56320)}}throw A.i(A.ah(a,0,1114111,null,null))},
mt(a,b,c,d,e,f,g,h,i){var s,r,q,p=b-1
if(0<=a&&a<100){a+=400
p-=4800}s=B.d.aj(h,1000)
g+=B.d.a_(h-s,1000)
r=i?Date.UTC(a,p,c,d,e,f,g):new Date(a,p,c,d,e,f,g).valueOf()
q=!0
if(!isNaN(r))if(!(r<-864e13))if(!(r>864e13))q=r===864e13&&s!==0
if(q)return null
return r},
an(a){if(a.date===void 0)a.date=new Date(a.a)
return a.date},
a9(a){return a.c?A.an(a).getUTCFullYear()+0:A.an(a).getFullYear()+0},
ay(a){return a.c?A.an(a).getUTCMonth()+1:A.an(a).getMonth()+1},
ax(a){return a.c?A.an(a).getUTCDate()+0:A.an(a).getDate()+0},
oZ(a){return a.c?A.an(a).getUTCHours()+0:A.an(a).getHours()+0},
p0(a){return a.c?A.an(a).getUTCMinutes()+0:A.an(a).getMinutes()+0},
p1(a){return a.c?A.an(a).getUTCSeconds()+0:A.an(a).getSeconds()+0},
p_(a){return a.c?A.an(a).getUTCMilliseconds()+0:A.an(a).getMilliseconds()+0},
p2(a){return B.d.aj((a.c?A.an(a).getUTCDay()+0:A.an(a).getDay()+0)+6,7)+1},
oY(a){var s=a.$thrownJsError
if(s==null)return null
return A.bp(s)},
rM(a){throw A.i(A.dh(a))},
a(a,b){if(a==null)J.a0(a)
throw A.i(A.es(a,b))},
es(a,b){var s,r="index"
if(!A.er(b))return new A.aU(!0,b,r,null)
s=J.a0(a)
if(b<0||b>=s)return A.fk(b,s,a,null,r)
return A.lm(b,r)},
dh(a){return new A.aU(!0,a,null,null)},
i(a){return A.a5(a,new Error())},
a5(a,b){var s
if(a==null)a=new A.b7()
b.dartException=a
s=A.t9
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:s})
b.name=""}else b.toString=s
return b},
t9(){return J.p(this.dartException)},
aZ(a,b){throw A.a5(a,b==null?new Error():b)},
bQ(a,b,c){var s
if(b==null)b=0
if(c==null)c=0
s=Error()
A.aZ(A.qA(a,b,c),s)},
qA(a,b,c){var s,r,q,p,o,n,m,l,k
if(typeof b=="string")s=b
else{r="[]=;add;removeWhere;retainWhere;removeRange;setRange;setInt8;setInt16;setInt32;setUint8;setUint16;setUint32;setFloat32;setFloat64".split(";")
q=r.length
p=b
if(p>q){c=p/q|0
p%=q}s=r[p]}o=typeof c=="string"?c:"modify;remove from;add to".split(";")[c]
n=t.j.b(a)?"list":"ByteData"
m=a.$flags|0
l="a "
if((m&4)!==0)k="constant "
else if((m&2)!==0){k="unmodifiable "
l="an "}else k=(m&1)!==0?"fixed-length ":""
return new A.cM("'"+s+"': Cannot "+o+" "+l+k+n)},
z(a){throw A.i(A.a4(a))},
b8(a){var s,r,q,p,o,n
a=A.dl(a.replace(String({}),"$receiver$"))
s=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(s==null)s=A.f([],t.s)
r=s.indexOf("\\$arguments\\$")
q=s.indexOf("\\$argumentsExpr\\$")
p=s.indexOf("\\$expr\\$")
o=s.indexOf("\\$method\\$")
n=s.indexOf("\\$receiver\\$")
return new A.jN(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),r,q,p,o,n)},
jO(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(s){return s.message}}(a)},
mP(a){return function($expr$){try{$expr$.$method$}catch(s){return s.message}}(a)},
l6(a,b){var s=b==null,r=s?null:b.method
return new A.dH(a,r,s?null:b.receiver)},
be(a){var s
if(a==null)return new A.fv(a)
if(a instanceof A.cj){s=a.a
return A.br(a,s==null?A.aY(s):s)}if(typeof a!=="object")return a
if("dartException" in a)return A.br(a,a.dartException)
return A.rd(a)},
br(a,b){if(t.B.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
rd(a){var s,r,q,p,o,n,m,l,k,j,i,h,g
if(!("message" in a))return a
s=a.message
if("number" in a&&typeof a.number=="number"){r=a.number
q=r&65535
if((B.d.bl(r,16)&8191)===10)switch(q){case 438:return A.br(a,A.l6(A.j(s)+" (Error "+q+")",null))
case 445:case 5007:A.j(s)
return A.br(a,new A.cx())}}if(a instanceof TypeError){p=$.nL()
o=$.nM()
n=$.nN()
m=$.nO()
l=$.nR()
k=$.nS()
j=$.nQ()
$.nP()
i=$.nU()
h=$.nT()
g=p.a7(s)
if(g!=null)return A.br(a,A.l6(A.h(s),g))
else{g=o.a7(s)
if(g!=null){g.method="call"
return A.br(a,A.l6(A.h(s),g))}else if(n.a7(s)!=null||m.a7(s)!=null||l.a7(s)!=null||k.a7(s)!=null||j.a7(s)!=null||m.a7(s)!=null||i.a7(s)!=null||h.a7(s)!=null){A.h(s)
return A.br(a,new A.cx())}}return A.br(a,new A.e5(typeof s=="string"?s:""))}if(a instanceof RangeError){if(typeof s=="string"&&s.indexOf("call stack")!==-1)return new A.cJ()
s=function(b){try{return String(b)}catch(f){}return null}(a)
return A.br(a,new A.aU(!1,null,null,typeof s=="string"?s.replace(/^RangeError:\s*/,""):s))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof s=="string"&&s==="too much recursion")return new A.cJ()
return a},
bp(a){var s
if(a instanceof A.cj)return a.b
if(a==null)return new A.cZ(a)
s=a.$cachedTrace
if(s!=null)return s
s=new A.cZ(a)
if(typeof a==="object")a.$cachedTrace=s
return s},
lJ(a){if(a==null)return J.aT(a)
if(typeof a=="object")return A.cy(a)
return J.aT(a)},
rz(a){if(typeof a=="number")return B.c.gM(a)
if(a instanceof A.en)return A.cy(a)
if(a instanceof A.aB)return a.gM(a)
return A.lJ(a)},
rG(a,b){var s,r,q,p=a.length
for(s=0;s<p;s=q){r=s+1
q=r+1
b.q(0,a[s],a[r])}return b},
rH(a,b){var s,r=a.length
for(s=0;s<r;++s)b.m(0,a[s])
return b},
qJ(a,b,c,d,e,f){t.Z.a(a)
switch(A.aj(b)){case 0:return a.$0()
case 1:return a.$1(c)
case 2:return a.$2(c,d)
case 3:return a.$3(c,d,e)
case 4:return a.$4(c,d,e,f)}throw A.i(new A.jW("Unsupported number of arguments for wrapped closure"))},
dk(a,b){var s=a.$identity
if(!!s)return s
s=A.rA(a,b)
a.$identity=s
return s},
rA(a,b){var s
switch(b){case 0:s=a.$0
break
case 1:s=a.$1
break
case 2:s=a.$2
break
case 3:s=a.$3
break
case 4:s=a.$4
break
default:s=null}if(s!=null)return s.bind(a)
return function(c,d,e){return function(f,g,h,i){return e(c,d,f,g,h,i)}}(a,b,A.qJ)},
oC(a2){var s,r,q,p,o,n,m,l,k,j,i=a2.co,h=a2.iS,g=a2.iI,f=a2.nDA,e=a2.aI,d=a2.fs,c=a2.cs,b=d[0],a=c[0],a0=i[b],a1=a2.fT
a1.toString
s=h?Object.create(new A.e0().constructor.prototype):Object.create(new A.bU(null,null).constructor.prototype)
s.$initialize=s.constructor
r=h?function static_tear_off(){this.$initialize()}:function tear_off(a3,a4){this.$initialize(a3,a4)}
s.constructor=r
r.prototype=s
s.$_name=b
s.$_target=a0
q=!h
if(q)p=A.mb(b,a0,g,f)
else{s.$static_name=b
p=a0}s.$S=A.oy(a1,h,g)
s[a]=p
for(o=p,n=1;n<d.length;++n){m=d[n]
if(typeof m=="string"){l=i[m]
k=m
m=l}else k=""
j=c[n]
if(j!=null){if(q)m=A.mb(k,m,g,f)
s[j]=m}if(n===e)o=m}s.$C=o
s.$R=a2.rC
s.$D=a2.dV
return r},
oy(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.i("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.oe)}throw A.i("Error in functionType of tearoff")},
oz(a,b,c,d){var s=A.m_
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,s)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,s)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,s)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,s)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,s)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,s)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,s)}},
mb(a,b,c,d){if(c)return A.oB(a,b,d)
return A.oz(b.length,d,a,b)},
oA(a,b,c,d){var s=A.m_,r=A.of
switch(b?-1:a){case 0:throw A.i(new A.e_("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,r,s)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,r,s)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,r,s)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,r,s)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,r,s)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,r,s)
default:return function(e,f,g){return function(){var q=[g(this)]
Array.prototype.push.apply(q,arguments)
return e.apply(f(this),q)}}(d,r,s)}},
oB(a,b,c){var s,r
if($.lY==null)$.lY=A.lX("interceptor")
if($.lZ==null)$.lZ=A.lX("receiver")
s=b.length
r=A.oA(s,c,a,b)
return r},
lD(a){return A.oC(a)},
oe(a,b){return A.d4(v.typeUniverse,A.aK(a.a),b)},
m_(a){return a.a},
of(a){return a.b},
lX(a){var s,r,q,p=new A.bU("receiver","interceptor"),o=Object.getOwnPropertyNames(p)
o.$flags=1
s=o
for(o=s.length,r=0;r<o;++r){q=s[r]
if(p[q]===a)return q}throw A.i(A.bT("Field name "+a+" not found.",null))},
ns(a){return v.getIsolateTag(a)},
rT(a){var s,r,q,p,o,n=A.h($.nt.$1(a)),m=$.kx[n]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.kB[n]
if(s!=null)return s
r=v.interceptorsByTag[n]
if(r==null){q=A.lx($.no.$2(a,n))
if(q!=null){m=$.kx[q]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.kB[q]
if(s!=null)return s
r=v.interceptorsByTag[q]
n=q}}if(r==null)return null
s=r.prototype
p=n[0]
if(p==="!"){m=A.kL(s)
$.kx[n]=m
Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}if(p==="~"){$.kB[n]=s
return s}if(p==="-"){o=A.kL(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}if(p==="+")return A.nv(a,s)
if(p==="*")throw A.i(A.mQ(n))
if(v.leafTags[n]===true){o=A.kL(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}else return A.nv(a,s)},
nv(a,b){var s=Object.getPrototypeOf(a)
Object.defineProperty(s,v.dispatchPropertyName,{value:J.lI(b,s,null,null),enumerable:false,writable:true,configurable:true})
return b},
kL(a){return J.lI(a,!1,null,!!a.$iav)},
rV(a,b,c){var s=b.prototype
if(v.leafTags[a]===true)return A.kL(s)
else return J.lI(s,c,null,null)},
rO(){if(!0===$.lG)return
$.lG=!0
A.rP()},
rP(){var s,r,q,p,o,n,m,l
$.kx=Object.create(null)
$.kB=Object.create(null)
A.rN()
s=v.interceptorsByTag
r=Object.getOwnPropertyNames(s)
if(typeof window!="undefined"){window
q=function(){}
for(p=0;p<r.length;++p){o=r[p]
n=$.nx.$1(o)
if(n!=null){m=A.rV(o,s[o],n)
if(m!=null){Object.defineProperty(n,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
q.prototype=n}}}}for(p=0;p<r.length;++p){o=r[p]
if(/^[A-Za-z_]/.test(o)){l=s[o]
s["!"+o]=l
s["~"+o]=l
s["-"+o]=l
s["+"+o]=l
s["*"+o]=l}}},
rN(){var s,r,q,p,o,n,m=B.C()
m=A.cc(B.D,A.cc(B.E,A.cc(B.q,A.cc(B.q,A.cc(B.F,A.cc(B.G,A.cc(B.H(B.r),m)))))))
if(typeof dartNativeDispatchHooksTransformer!="undefined"){s=dartNativeDispatchHooksTransformer
if(typeof s=="function")s=[s]
if(Array.isArray(s))for(r=0;r<s.length;++r){q=s[r]
if(typeof q=="function")m=q(m)||m}}p=m.getTag
o=m.getUnknownTag
n=m.prototypeForTag
$.nt=new A.ky(p)
$.no=new A.kz(o)
$.nx=new A.kA(n)},
cc(a,b){return a(b)||b},
rC(a,b){var s=b.length,r=v.rttc[""+s+";"+a]
if(r==null)return null
if(s===0)return r
if(s===r.length)return r.apply(null,b)
return r(b)},
ml(a,b,c,d,e,f){var s=b?"m":"",r=c?"":"i",q=d?"u":"",p=e?"s":"",o=function(g,h){try{return new RegExp(g,h)}catch(n){return n}}(a,s+r+q+p+f)
if(o instanceof RegExp)return o
throw A.i(A.ff("Illegal RegExp pattern ("+String(o)+")",a))},
P(a,b,c){var s
if(typeof b=="string")return a.indexOf(b,c)>=0
else if(b instanceof A.bw){s=B.a.H(a,c)
return b.b.test(s)}else return!J.kU(b,B.a.H(a,c)).gJ(0)},
nr(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
dl(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
n(a,b,c){var s
if(typeof b=="string")return A.t6(a,b,c)
if(b instanceof A.bw){s=b.gbS()
s.lastIndex=0
return a.replace(s,A.nr(c))}return A.t5(a,b,c)},
t5(a,b,c){var s,r,q,p
for(s=J.kU(b,a),s=s.gu(s),r=0,q="";s.l();){p=s.gp()
q=q+a.substring(r,p.gba())+c
r=p.gaH()}s=q+a.substring(r)
return s.charCodeAt(0)==0?s:s},
t6(a,b,c){var s,r,q
if(b===""){if(a==="")return c
s=a.length
for(r=c,q=0;q<s;++q)r=r+a[q]+c
return r.charCodeAt(0)==0?r:r}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.dl(b),"g"),A.nr(c))},
nn(a){return a},
aF(a,b,c,d){var s,r,q,p,o,n,m
for(s=b.a8(0,a),s=new A.c3(s.a,s.b,s.c),r=t.e,q=0,p="";s.l();){o=s.d
if(o==null)o=r.a(o)
n=o.b
m=n.index
p=p+A.j(A.nn(B.a.L(a,q,m)))+A.j(c.$1(o))
q=m+n[0].length}s=p+A.j(A.nn(B.a.H(a,q)))
return s.charCodeAt(0)==0?s:s},
t7(a,b,c,d){var s,r,q=b.aY(0,a,d),p=new A.c3(q.a,q.b,q.c)
if(!p.l())return a
s=p.d
if(s==null)s=t.e.a(s)
r=A.j(c.$1(s))
return B.a.dH(a,s.b.index,s.gaH(),r)},
aR:function aR(a,b){this.a=a
this.b=b},
cW:function cW(a,b){this.a=a
this.b=b},
ai:function ai(a,b){this.a=a
this.b=b},
c5:function c5(a,b){this.a=a
this.b=b},
cX:function cX(a,b){this.a=a
this.b=b},
bc:function bc(a,b){this.a=a
this.b=b},
ch:function ch(){},
ci:function ci(a,b,c){this.a=a
this.b=b
this.$ti=c},
bI:function bI(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
bW:function bW(){},
ak:function ak(a,b,c){this.a=a
this.b=b
this.$ti=c},
b2:function b2(a,b){this.a=a
this.$ti=b},
fw:function fw(a){this.a=a},
cH:function cH(){},
jN:function jN(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
cx:function cx(){},
dH:function dH(a,b,c){this.a=a
this.b=b
this.c=c},
e5:function e5(a){this.a=a},
fv:function fv(a){this.a=a},
cj:function cj(a,b){this.a=a
this.b=b},
cZ:function cZ(a){this.a=a
this.b=null},
bg:function bg(){},
dt:function dt(){},
du:function du(){},
e3:function e3(){},
e0:function e0(){},
bU:function bU(a,b){this.a=a
this.b=b},
e_:function e_(a){this.a=a},
aM:function aM(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
fm:function fm(a){this.a=a},
fq:function fq(a,b){this.a=a
this.b=b
this.c=null},
aN:function aN(a,b){this.a=a
this.$ti=b},
b5:function b5(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
al:function al(a,b){this.a=a
this.$ti=b},
as:function as(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
a8:function a8(a,b){this.a=a
this.$ti=b},
b4:function b4(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
co:function co(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
ky:function ky(a){this.a=a},
kz:function kz(a){this.a=a},
kA:function kA(a){this.a=a},
aB:function aB(){},
aQ:function aQ(){},
bw:function bw(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
cR:function cR(a){this.b=a},
e7:function e7(a,b,c){this.a=a
this.b=b
this.c=c},
c3:function c3(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
e2:function e2(a,b){this.a=a
this.c=b},
ek:function ek(a,b,c){this.a=a
this.b=b
this.c=c},
el:function el(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
t8(a){throw A.a5(A.mn(a),new Error())},
nz(){throw A.a5(A.mn(""),new Error())},
q6(a){var s=new A.k6(a)
return s.b=s},
k6:function k6(a){this.b=null
this.c=a},
bd(a,b,c){if(a>>>0!==a||a>=c)throw A.i(A.es(b,a))},
bY:function bY(){},
cv:function cv(){},
dJ:function dJ(){},
bZ:function bZ(){},
ct:function ct(){},
cu:function cu(){},
dK:function dK(){},
dL:function dL(){},
dM:function dM(){},
dN:function dN(){},
dO:function dO(){},
dP:function dP(){},
dQ:function dQ(){},
cw:function cw(){},
dR:function dR(){},
cS:function cS(){},
cT:function cT(){},
cU:function cU(){},
cV:function cV(){},
ln(a,b){var s=b.c
return s==null?b.c=A.d2(a,"aL",[b.x]):s},
mF(a){var s=a.w
if(s===6||s===7)return A.mF(a.x)
return s===11||s===12},
pR(a){return a.as},
a3(a){return A.ki(v.typeUniverse,a,!1)},
bL(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=a2.w
switch(a0){case 5:case 1:case 2:case 3:case 4:return a2
case 6:s=a2.x
r=A.bL(a1,s,a3,a4)
if(r===s)return a2
return A.n0(a1,r,!0)
case 7:s=a2.x
r=A.bL(a1,s,a3,a4)
if(r===s)return a2
return A.n_(a1,r,!0)
case 8:q=a2.y
p=A.cb(a1,q,a3,a4)
if(p===q)return a2
return A.d2(a1,a2.x,p)
case 9:o=a2.x
n=A.bL(a1,o,a3,a4)
m=a2.y
l=A.cb(a1,m,a3,a4)
if(n===o&&l===m)return a2
return A.lv(a1,n,l)
case 10:k=a2.x
j=a2.y
i=A.cb(a1,j,a3,a4)
if(i===j)return a2
return A.n1(a1,k,i)
case 11:h=a2.x
g=A.bL(a1,h,a3,a4)
f=a2.y
e=A.ra(a1,f,a3,a4)
if(g===h&&e===f)return a2
return A.mZ(a1,g,e)
case 12:d=a2.y
a4+=d.length
c=A.cb(a1,d,a3,a4)
o=a2.x
n=A.bL(a1,o,a3,a4)
if(c===d&&n===o)return a2
return A.lw(a1,n,c,!0)
case 13:b=a2.x
if(b<a4)return a2
a=a3[b-a4]
if(a==null)return a2
return a
default:throw A.i(A.dq("Attempted to substitute unexpected RTI kind "+a0))}},
cb(a,b,c,d){var s,r,q,p,o=b.length,n=A.kj(o)
for(s=!1,r=0;r<o;++r){q=b[r]
p=A.bL(a,q,c,d)
if(p!==q)s=!0
n[r]=p}return s?n:b},
rb(a,b,c,d){var s,r,q,p,o,n,m=b.length,l=A.kj(m)
for(s=!1,r=0;r<m;r+=3){q=b[r]
p=b[r+1]
o=b[r+2]
n=A.bL(a,o,c,d)
if(n!==o)s=!0
l.splice(r,3,q,p,n)}return s?l:b},
ra(a,b,c,d){var s,r=b.a,q=A.cb(a,r,c,d),p=b.b,o=A.cb(a,p,c,d),n=b.c,m=A.rb(a,n,c,d)
if(q===r&&o===p&&m===n)return b
s=new A.ed()
s.a=q
s.b=o
s.c=m
return s},
f(a,b){a[v.arrayRti]=b
return a},
nq(a){var s=a.$S
if(s!=null){if(typeof s=="number")return A.rK(s)
return a.$S()}return null},
rQ(a,b){var s
if(A.mF(b))if(a instanceof A.bg){s=A.nq(a)
if(s!=null)return s}return A.aK(a)},
aK(a){if(a instanceof A.k)return A.r(a)
if(Array.isArray(a))return A.x(a)
return A.lz(J.bO(a))},
x(a){var s=a[v.arrayRti],r=t.gn
if(s==null)return r
if(s.constructor!==r.constructor)return r
return s},
r(a){var s=a.$ti
return s!=null?s:A.lz(a)},
lz(a){var s=a.constructor,r=s.$ccache
if(r!=null)return r
return A.qH(a,s)},
qH(a,b){var s=a instanceof A.bg?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,r=A.qo(v.typeUniverse,s.name)
b.$ccache=r
return r},
rK(a){var s,r=v.types,q=r[a]
if(typeof q=="string"){s=A.ki(v.typeUniverse,q,!1)
r[a]=s
return s}return q},
rJ(a){return A.bN(A.r(a))},
lC(a){var s
if(a instanceof A.aB)return A.rF(a.$r,a.bQ())
s=a instanceof A.bg?A.nq(a):null
if(s!=null)return s
if(t.dm.b(a))return J.o8(a).a
if(Array.isArray(a))return A.x(a)
return A.aK(a)},
bN(a){var s=a.r
return s==null?a.r=new A.en(a):s},
rF(a,b){var s,r,q=b,p=q.length
if(p===0)return t.bQ
if(0>=p)return A.a(q,0)
s=A.d4(v.typeUniverse,A.lC(q[0]),"@<0>")
for(r=1;r<p;++r){if(!(r<q.length))return A.a(q,r)
s=A.n2(v.typeUniverse,s,A.lC(q[r]))}return A.d4(v.typeUniverse,s,a)},
aS(a){return A.bN(A.ki(v.typeUniverse,a,!1))},
qG(a){var s=this
s.b=A.r8(s)
return s.b(a)},
r8(a){var s,r,q,p,o
if(a===t.K)return A.qP
if(A.bP(a))return A.qT
s=a.w
if(s===6)return A.qE
if(s===1)return A.nd
if(s===7)return A.qK
r=A.r7(a)
if(r!=null)return r
if(s===8){q=a.x
if(a.y.every(A.bP)){a.f="$i"+q
if(q==="q")return A.qN
if(a===t.m)return A.qM
return A.qS}}else if(s===10){p=A.rC(a.x,a.y)
o=p==null?A.nd:p
return o==null?A.aY(o):o}return A.qC},
r7(a){if(a.w===8){if(a===t.S)return A.er
if(a===t.i||a===t.o)return A.qO
if(a===t.N)return A.qR
if(a===t.y)return A.ko}return null},
qF(a){var s=this,r=A.qB
if(A.bP(s))r=A.qu
else if(s===t.K)r=A.aY
else if(A.ce(s)){r=A.qD
if(s===t.h6)r=A.qs
else if(s===t.dk)r=A.lx
else if(s===t.fQ)r=A.qq
else if(s===t.e6)r=A.J
else if(s===t.cD)r=A.qr
else if(s===t.an)r=A.qt}else if(s===t.S)r=A.aj
else if(s===t.N)r=A.h
else if(s===t.y)r=A.eq
else if(s===t.o)r=A.d7
else if(s===t.i)r=A.aJ
else if(s===t.m)r=A.n6
s.a=r
return s.a(a)},
qC(a){var s=this
if(a==null)return A.ce(s)
return A.rS(v.typeUniverse,A.rQ(a,s),s)},
qE(a){if(a==null)return!0
return this.x.b(a)},
qS(a){var s,r=this
if(a==null)return A.ce(r)
s=r.f
if(a instanceof A.k)return!!a[s]
return!!J.bO(a)[s]},
qN(a){var s,r=this
if(a==null)return A.ce(r)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
s=r.f
if(a instanceof A.k)return!!a[s]
return!!J.bO(a)[s]},
qM(a){var s=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.k)return!!a[s.f]
return!0}if(typeof a=="function")return!0
return!1},
nc(a){if(typeof a=="object"){if(a instanceof A.k)return t.m.b(a)
return!0}if(typeof a=="function")return!0
return!1},
qB(a){var s=this
if(a==null){if(A.ce(s))return a}else if(s.b(a))return a
throw A.a5(A.n8(a,s),new Error())},
qD(a){var s=this
if(a==null||s.b(a))return a
throw A.a5(A.n8(a,s),new Error())},
n8(a,b){return new A.d0("TypeError: "+A.mR(a,A.aD(b,null)))},
mR(a,b){return A.dA(a)+": type '"+A.aD(A.lC(a),null)+"' is not a subtype of type '"+b+"'"},
aI(a,b){return new A.d0("TypeError: "+A.mR(a,b))},
qK(a){var s=this
return s.x.b(a)||A.ln(v.typeUniverse,s).b(a)},
qP(a){return a!=null},
aY(a){if(a!=null)return a
throw A.a5(A.aI(a,"Object"),new Error())},
qT(a){return!0},
qu(a){return a},
nd(a){return!1},
ko(a){return!0===a||!1===a},
eq(a){if(!0===a)return!0
if(!1===a)return!1
throw A.a5(A.aI(a,"bool"),new Error())},
qq(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.a5(A.aI(a,"bool?"),new Error())},
aJ(a){if(typeof a=="number")return a
throw A.a5(A.aI(a,"double"),new Error())},
qr(a){if(typeof a=="number")return a
if(a==null)return a
throw A.a5(A.aI(a,"double?"),new Error())},
er(a){return typeof a=="number"&&Math.floor(a)===a},
aj(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.a5(A.aI(a,"int"),new Error())},
qs(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.a5(A.aI(a,"int?"),new Error())},
qO(a){return typeof a=="number"},
d7(a){if(typeof a=="number")return a
throw A.a5(A.aI(a,"num"),new Error())},
J(a){if(typeof a=="number")return a
if(a==null)return a
throw A.a5(A.aI(a,"num?"),new Error())},
qR(a){return typeof a=="string"},
h(a){if(typeof a=="string")return a
throw A.a5(A.aI(a,"String"),new Error())},
lx(a){if(typeof a=="string")return a
if(a==null)return a
throw A.a5(A.aI(a,"String?"),new Error())},
n6(a){if(A.nc(a))return a
throw A.a5(A.aI(a,"JSObject"),new Error())},
qt(a){if(a==null)return a
if(A.nc(a))return a
throw A.a5(A.aI(a,"JSObject?"),new Error())},
nl(a,b){var s,r,q
for(s="",r="",q=0;q<a.length;++q,r=", ")s+=r+A.aD(a[q],b)
return s},
qZ(a,b){var s,r,q,p,o,n,m=a.x,l=a.y
if(""===m)return"("+A.nl(l,b)+")"
s=l.length
r=m.split(",")
q=r.length-s
for(p="(",o="",n=0;n<s;++n,o=", "){p+=o
if(q===0)p+="{"
p+=A.aD(l[n],b)
if(q>=0)p+=" "+r[q];++q}return p+"})"},
n9(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=", ",a2=null
if(a5!=null){s=a5.length
if(a4==null)a4=A.f([],t.s)
else a2=a4.length
r=a4.length
for(q=s;q>0;--q)B.b.m(a4,"T"+(r+q))
for(p=t.X,o="<",n="",q=0;q<s;++q,n=a1){m=a4.length
l=m-1-q
if(!(l>=0))return A.a(a4,l)
o=o+n+a4[l]
k=a5[q]
j=k.w
if(!(j===2||j===3||j===4||j===5||k===p))o+=" extends "+A.aD(k,a4)}o+=">"}else o=""
p=a3.x
i=a3.y
h=i.a
g=h.length
f=i.b
e=f.length
d=i.c
c=d.length
b=A.aD(p,a4)
for(a="",a0="",q=0;q<g;++q,a0=a1)a+=a0+A.aD(h[q],a4)
if(e>0){a+=a0+"["
for(a0="",q=0;q<e;++q,a0=a1)a+=a0+A.aD(f[q],a4)
a+="]"}if(c>0){a+=a0+"{"
for(a0="",q=0;q<c;q+=3,a0=a1){a+=a0
if(d[q+1])a+="required "
a+=A.aD(d[q+2],a4)+" "+d[q]}a+="}"}if(a2!=null){a4.toString
a4.length=a2}return o+"("+a+") => "+b},
aD(a,b){var s,r,q,p,o,n,m,l=a.w
if(l===5)return"erased"
if(l===2)return"dynamic"
if(l===3)return"void"
if(l===1)return"Never"
if(l===4)return"any"
if(l===6){s=a.x
r=A.aD(s,b)
q=s.w
return(q===11||q===12?"("+r+")":r)+"?"}if(l===7)return"FutureOr<"+A.aD(a.x,b)+">"
if(l===8){p=A.rc(a.x)
o=a.y
return o.length>0?p+("<"+A.nl(o,b)+">"):p}if(l===10)return A.qZ(a,b)
if(l===11)return A.n9(a,b,null)
if(l===12)return A.n9(a.x,b,a.y)
if(l===13){n=a.x
m=b.length
n=m-1-n
if(!(n>=0&&n<m))return A.a(b,n)
return b[n]}return"?"},
rc(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
qp(a,b){var s=a.tR[b]
while(typeof s=="string")s=a.tR[s]
return s},
qo(a,b){var s,r,q,p,o,n=a.eT,m=n[b]
if(m==null)return A.ki(a,b,!1)
else if(typeof m=="number"){s=m
r=A.d3(a,5,"#")
q=A.kj(s)
for(p=0;p<s;++p)q[p]=r
o=A.d2(a,b,q)
n[b]=o
return o}else return m},
qn(a,b){return A.n4(a.tR,b)},
qm(a,b){return A.n4(a.eT,b)},
ki(a,b,c){var s,r=a.eC,q=r.get(b)
if(q!=null)return q
s=A.mW(A.mU(a,null,b,!1))
r.set(b,s)
return s},
d4(a,b,c){var s,r,q=b.z
if(q==null)q=b.z=new Map()
s=q.get(c)
if(s!=null)return s
r=A.mW(A.mU(a,b,c,!0))
q.set(c,r)
return r},
n2(a,b,c){var s,r,q,p=b.Q
if(p==null)p=b.Q=new Map()
s=c.as
r=p.get(s)
if(r!=null)return r
q=A.lv(a,b,c.w===9?c.y:[c])
p.set(s,q)
return q},
bn(a,b){b.a=A.qF
b.b=A.qG
return b},
d3(a,b,c){var s,r,q=a.eC.get(c)
if(q!=null)return q
s=new A.aO(null,null)
s.w=b
s.as=c
r=A.bn(a,s)
a.eC.set(c,r)
return r},
n0(a,b,c){var s,r=b.as+"?",q=a.eC.get(r)
if(q!=null)return q
s=A.qk(a,b,r,c)
a.eC.set(r,s)
return s},
qk(a,b,c,d){var s,r,q
if(d){s=b.w
r=!0
if(!A.bP(b))if(!(b===t.a||b===t.T))if(s!==6)r=s===7&&A.ce(b.x)
if(r)return b
else if(s===1)return t.a}q=new A.aO(null,null)
q.w=6
q.x=b
q.as=c
return A.bn(a,q)},
n_(a,b,c){var s,r=b.as+"/",q=a.eC.get(r)
if(q!=null)return q
s=A.qi(a,b,r,c)
a.eC.set(r,s)
return s},
qi(a,b,c,d){var s,r
if(d){s=b.w
if(A.bP(b)||b===t.K)return b
else if(s===1)return A.d2(a,"aL",[b])
else if(b===t.a||b===t.T)return t.eH}r=new A.aO(null,null)
r.w=7
r.x=b
r.as=c
return A.bn(a,r)},
ql(a,b){var s,r,q=""+b+"^",p=a.eC.get(q)
if(p!=null)return p
s=new A.aO(null,null)
s.w=13
s.x=b
s.as=q
r=A.bn(a,s)
a.eC.set(q,r)
return r},
d1(a){var s,r,q,p=a.length
for(s="",r="",q=0;q<p;++q,r=",")s+=r+a[q].as
return s},
qh(a){var s,r,q,p,o,n=a.length
for(s="",r="",q=0;q<n;q+=3,r=","){p=a[q]
o=a[q+1]?"!":":"
s+=r+p+o+a[q+2].as}return s},
d2(a,b,c){var s,r,q,p=b
if(c.length>0)p+="<"+A.d1(c)+">"
s=a.eC.get(p)
if(s!=null)return s
r=new A.aO(null,null)
r.w=8
r.x=b
r.y=c
if(c.length>0)r.c=c[0]
r.as=p
q=A.bn(a,r)
a.eC.set(p,q)
return q},
lv(a,b,c){var s,r,q,p,o,n
if(b.w===9){s=b.x
r=b.y.concat(c)}else{r=c
s=b}q=s.as+(";<"+A.d1(r)+">")
p=a.eC.get(q)
if(p!=null)return p
o=new A.aO(null,null)
o.w=9
o.x=s
o.y=r
o.as=q
n=A.bn(a,o)
a.eC.set(q,n)
return n},
n1(a,b,c){var s,r,q="+"+(b+"("+A.d1(c)+")"),p=a.eC.get(q)
if(p!=null)return p
s=new A.aO(null,null)
s.w=10
s.x=b
s.y=c
s.as=q
r=A.bn(a,s)
a.eC.set(q,r)
return r},
mZ(a,b,c){var s,r,q,p,o,n=b.as,m=c.a,l=m.length,k=c.b,j=k.length,i=c.c,h=i.length,g="("+A.d1(m)
if(j>0){s=l>0?",":""
g+=s+"["+A.d1(k)+"]"}if(h>0){s=l>0?",":""
g+=s+"{"+A.qh(i)+"}"}r=n+(g+")")
q=a.eC.get(r)
if(q!=null)return q
p=new A.aO(null,null)
p.w=11
p.x=b
p.y=c
p.as=r
o=A.bn(a,p)
a.eC.set(r,o)
return o},
lw(a,b,c,d){var s,r=b.as+("<"+A.d1(c)+">"),q=a.eC.get(r)
if(q!=null)return q
s=A.qj(a,b,c,r,d)
a.eC.set(r,s)
return s},
qj(a,b,c,d,e){var s,r,q,p,o,n,m,l
if(e){s=c.length
r=A.kj(s)
for(q=0,p=0;p<s;++p){o=c[p]
if(o.w===1){r[p]=o;++q}}if(q>0){n=A.bL(a,b,r,0)
m=A.cb(a,c,r,0)
return A.lw(a,n,m,c!==m)}}l=new A.aO(null,null)
l.w=12
l.x=b
l.y=c
l.as=d
return A.bn(a,l)},
mU(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
mW(a){var s,r,q,p,o,n,m,l=a.r,k=a.s
for(s=l.length,r=0;r<s;){q=l.charCodeAt(r)
if(q>=48&&q<=57)r=A.qa(r+1,q,l,k)
else if((((q|32)>>>0)-97&65535)<26||q===95||q===36||q===124)r=A.mV(a,r,l,k,!1)
else if(q===46)r=A.mV(a,r,l,k,!0)
else{++r
switch(q){case 44:break
case 58:k.push(!1)
break
case 33:k.push(!0)
break
case 59:k.push(A.bJ(a.u,a.e,k.pop()))
break
case 94:k.push(A.ql(a.u,k.pop()))
break
case 35:k.push(A.d3(a.u,5,"#"))
break
case 64:k.push(A.d3(a.u,2,"@"))
break
case 126:k.push(A.d3(a.u,3,"~"))
break
case 60:k.push(a.p)
a.p=k.length
break
case 62:A.qc(a,k)
break
case 38:A.qb(a,k)
break
case 63:p=a.u
k.push(A.n0(p,A.bJ(p,a.e,k.pop()),a.n))
break
case 47:p=a.u
k.push(A.n_(p,A.bJ(p,a.e,k.pop()),a.n))
break
case 40:k.push(-3)
k.push(a.p)
a.p=k.length
break
case 41:A.q9(a,k)
break
case 91:k.push(a.p)
a.p=k.length
break
case 93:o=k.splice(a.p)
A.mX(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-1)
break
case 123:k.push(a.p)
a.p=k.length
break
case 125:o=k.splice(a.p)
A.qe(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-2)
break
case 43:n=l.indexOf("(",r)
k.push(l.substring(r,n))
k.push(-4)
k.push(a.p)
a.p=k.length
r=n+1
break
default:throw"Bad character "+q}}}m=k.pop()
return A.bJ(a.u,a.e,m)},
qa(a,b,c,d){var s,r,q=b-48
for(s=c.length;a<s;++a){r=c.charCodeAt(a)
if(!(r>=48&&r<=57))break
q=q*10+(r-48)}d.push(q)
return a},
mV(a,b,c,d,e){var s,r,q,p,o,n,m=b+1
for(s=c.length;m<s;++m){r=c.charCodeAt(m)
if(r===46){if(e)break
e=!0}else{if(!((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124))q=r>=48&&r<=57
else q=!0
if(!q)break}}p=c.substring(b,m)
if(e){s=a.u
o=a.e
if(o.w===9)o=o.x
n=A.qp(s,o.x)[p]
if(n==null)A.aZ('No "'+p+'" in "'+A.pR(o)+'"')
d.push(A.d4(s,o,n))}else d.push(p)
return m},
qc(a,b){var s,r=a.u,q=A.mT(a,b),p=b.pop()
if(typeof p=="string")b.push(A.d2(r,p,q))
else{s=A.bJ(r,a.e,p)
switch(s.w){case 11:b.push(A.lw(r,s,q,a.n))
break
default:b.push(A.lv(r,s,q))
break}}},
q9(a,b){var s,r,q,p=a.u,o=b.pop(),n=null,m=null
if(typeof o=="number")switch(o){case-1:n=b.pop()
break
case-2:m=b.pop()
break
default:b.push(o)
break}else b.push(o)
s=A.mT(a,b)
o=b.pop()
switch(o){case-3:o=b.pop()
if(n==null)n=p.sEA
if(m==null)m=p.sEA
r=A.bJ(p,a.e,o)
q=new A.ed()
q.a=s
q.b=n
q.c=m
b.push(A.mZ(p,r,q))
return
case-4:b.push(A.n1(p,b.pop(),s))
return
default:throw A.i(A.dq("Unexpected state under `()`: "+A.j(o)))}},
qb(a,b){var s=b.pop()
if(0===s){b.push(A.d3(a.u,1,"0&"))
return}if(1===s){b.push(A.d3(a.u,4,"1&"))
return}throw A.i(A.dq("Unexpected extended operation "+A.j(s)))},
mT(a,b){var s=b.splice(a.p)
A.mX(a.u,a.e,s)
a.p=b.pop()
return s},
bJ(a,b,c){if(typeof c=="string")return A.d2(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.qd(a,b,c)}else return c},
mX(a,b,c){var s,r=c.length
for(s=0;s<r;++s)c[s]=A.bJ(a,b,c[s])},
qe(a,b,c){var s,r=c.length
for(s=2;s<r;s+=3)c[s]=A.bJ(a,b,c[s])},
qd(a,b,c){var s,r,q=b.w
if(q===9){if(c===0)return b.x
s=b.y
r=s.length
if(c<=r)return s[c-1]
c-=r
b=b.x
q=b.w}else if(c===0)return b
if(q!==8)throw A.i(A.dq("Indexed base must be an interface type"))
s=b.y
if(c<=s.length)return s[c-1]
throw A.i(A.dq("Bad index "+c+" for "+b.t(0)))},
rS(a,b,c){var s,r=b.d
if(r==null)r=b.d=new Map()
s=r.get(c)
if(s==null){s=A.a2(a,b,null,c,null)
r.set(c,s)}return s},
a2(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b===d)return!0
if(A.bP(d))return!0
s=b.w
if(s===4)return!0
if(A.bP(b))return!1
if(b.w===1)return!0
r=s===13
if(r)if(A.a2(a,c[b.x],c,d,e))return!0
q=d.w
p=t.a
if(b===p||b===t.T){if(q===7)return A.a2(a,b,c,d.x,e)
return d===p||d===t.T||q===6}if(d===t.K){if(s===7)return A.a2(a,b.x,c,d,e)
return s!==6}if(s===7){if(!A.a2(a,b.x,c,d,e))return!1
return A.a2(a,A.ln(a,b),c,d,e)}if(s===6)return A.a2(a,p,c,d,e)&&A.a2(a,b.x,c,d,e)
if(q===7){if(A.a2(a,b,c,d.x,e))return!0
return A.a2(a,b,c,A.ln(a,d),e)}if(q===6)return A.a2(a,b,c,p,e)||A.a2(a,b,c,d.x,e)
if(r)return!1
p=s!==11
if((!p||s===12)&&d===t.Z)return!0
o=s===10
if(o&&d===t.gT)return!0
if(q===12){if(b===t.g)return!0
if(s!==12)return!1
n=b.y
m=d.y
l=n.length
if(l!==m.length)return!1
c=c==null?n:n.concat(c)
e=e==null?m:m.concat(e)
for(k=0;k<l;++k){j=n[k]
i=m[k]
if(!A.a2(a,j,c,i,e)||!A.a2(a,i,e,j,c))return!1}return A.nb(a,b.x,c,d.x,e)}if(q===11){if(b===t.g)return!0
if(p)return!1
return A.nb(a,b,c,d,e)}if(s===8){if(q!==8)return!1
return A.qL(a,b,c,d,e)}if(o&&q===10)return A.qQ(a,b,c,d,e)
return!1},
nb(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
if(!A.a2(a3,a4.x,a5,a6.x,a7))return!1
s=a4.y
r=a6.y
q=s.a
p=r.a
o=q.length
n=p.length
if(o>n)return!1
m=n-o
l=s.b
k=r.b
j=l.length
i=k.length
if(o+j<n+i)return!1
for(h=0;h<o;++h){g=q[h]
if(!A.a2(a3,p[h],a7,g,a5))return!1}for(h=0;h<m;++h){g=l[h]
if(!A.a2(a3,p[o+h],a7,g,a5))return!1}for(h=0;h<i;++h){g=l[m+h]
if(!A.a2(a3,k[h],a7,g,a5))return!1}f=s.c
e=r.c
d=f.length
c=e.length
for(b=0,a=0;a<c;a+=3){a0=e[a]
for(;;){if(b>=d)return!1
a1=f[b]
b+=3
if(a0<a1)return!1
a2=f[b-2]
if(a1<a0){if(a2)return!1
continue}g=e[a+1]
if(a2&&!g)return!1
g=f[b-1]
if(!A.a2(a3,e[a+2],a7,g,a5))return!1
break}}while(b<d){if(f[b+1])return!1
b+=3}return!0},
qL(a,b,c,d,e){var s,r,q,p,o,n=b.x,m=d.x
while(n!==m){s=a.tR[n]
if(s==null)return!1
if(typeof s=="string"){n=s
continue}r=s[m]
if(r==null)return!1
q=r.length
p=q>0?new Array(q):v.typeUniverse.sEA
for(o=0;o<q;++o)p[o]=A.d4(a,b,r[o])
return A.n5(a,p,null,c,d.y,e)}return A.n5(a,b.y,null,c,d.y,e)},
n5(a,b,c,d,e,f){var s,r=b.length
for(s=0;s<r;++s)if(!A.a2(a,b[s],d,e[s],f))return!1
return!0},
qQ(a,b,c,d,e){var s,r=b.y,q=d.y,p=r.length
if(p!==q.length)return!1
if(b.x!==d.x)return!1
for(s=0;s<p;++s)if(!A.a2(a,r[s],c,q[s],e))return!1
return!0},
ce(a){var s=a.w,r=!0
if(!(a===t.a||a===t.T))if(!A.bP(a))if(s!==6)r=s===7&&A.ce(a.x)
return r},
bP(a){var s=a.w
return s===2||s===3||s===4||s===5||a===t.X},
n4(a,b){var s,r,q=Object.keys(b),p=q.length
for(s=0;s<p;++s){r=q[s]
a[r]=b[r]}},
kj(a){return a>0?new Array(a):v.typeUniverse.sEA},
aO:function aO(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
ed:function ed(){this.c=this.b=this.a=null},
en:function en(a){this.a=a},
ec:function ec(){},
d0:function d0(a){this.a=a},
q2(){var s,r,q
if(self.scheduleImmediate!=null)return A.re()
if(self.MutationObserver!=null&&self.document!=null){s={}
r=self.document.createElement("div")
q=self.document.createElement("span")
s.a=null
new self.MutationObserver(A.dk(new A.jQ(s),1)).observe(r,{childList:true})
return new A.jP(s,r,q)}else if(self.setImmediate!=null)return A.rf()
return A.rg()},
q3(a){self.scheduleImmediate(A.dk(new A.jR(t.M.a(a)),0))},
q4(a){self.setImmediate(A.dk(new A.jS(t.M.a(a)),0))},
q5(a){A.mO(B.L,t.M.a(a))},
mO(a,b){var s=B.d.a_(a.a,1000)
return A.qf(s<0?0:s,b)},
qf(a,b){var s=new A.d_()
s.cC(a,b)
return s},
qg(a,b){var s=new A.d_()
s.cD(a,b)
return s},
de(a){return new A.e8(new A.aa($.R,a.i("aa<0>")),a.i("e8<0>"))},
da(a,b){a.$2(0,null)
b.b=!0
return b.a},
c8(a,b){A.qv(a,b)},
d9(a,b){var s,r,q=b.$ti
q.i("1/?").a(a)
s=a==null?q.c.a(a):a
if(!b.b)b.a.cG(s)
else{r=b.a
if(q.i("aL<1>").b(s))r.bE(s)
else r.bI(s)}},
d8(a,b){var s=A.be(a),r=A.bp(a),q=b.b,p=b.a
if(q)p.be(new A.aq(s,r))
else p.bD(new A.aq(s,r))},
qv(a,b){var s,r,q=new A.kk(b),p=new A.kl(b)
if(a instanceof A.aa)a.c5(q,p,t.z)
else{s=t.z
if(a instanceof A.aa)a.b7(q,p,s)
else{r=new A.aa($.R,t._)
r.a=8
r.c=a
r.c5(q,p,s)}}},
dg(a){var s=function(b,c){return function(d,e){while(true){try{b(d,e)
break}catch(r){e=r
d=c}}}}(a,1)
return $.R.bw(new A.kt(s),t.H,t.S,t.z)},
mY(a,b,c){return 0},
kW(a){var s
if(t.B.b(a)){s=a.gaP()
if(s!=null)return s}return B.J},
lr(a,b,c){var s,r,q,p,o={},n=o.a=a
for(s=t._;r=n.a,(r&4)!==0;n=a){a=s.a(n.c)
o.a=a}if(n===b){s=A.pS()
b.bD(new A.aq(new A.aU(!0,n,null,"Cannot complete a future with itself"),s))
return}q=b.a&1
s=n.a=r|q
if((s&24)===0){p=t.F.a(b.c)
b.a=b.a&1|4
b.c=n
n.bU(p)
return}if(!c)if(b.c==null)n=(s&16)===0||q!==0
else n=!1
else n=!0
if(n){p=b.aV()
b.aT(o.a)
A.c4(b,p)
return}b.a^=2
b.b.ap(new A.k_(o,b))},
c4(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=d.a=a
for(s=t.t,r=t.F;;){q={}
p=c.a
o=(p&16)===0
n=!o
if(b==null){if(n&&(p&1)===0){m=s.a(c.c)
c.b.bq(m.a,m.b)}return}q.a=b
l=b.a
for(c=b;l!=null;c=l,l=k){c.a=null
A.c4(d.a,c)
q.a=l
k=l.a}p=d.a
j=p.c
q.b=n
q.c=j
if(o){i=c.c
i=(i&1)!==0||(i&15)===8}else i=!0
if(i){h=c.b.b
if(n){c=p.b
c=!(c===h||c.gan()===h.gan())}else c=!1
if(c){c=d.a
m=s.a(c.c)
c.b.bq(m.a,m.b)
return}g=$.R
if(g!==h)$.R=h
else g=null
c=q.a.c
if((c&15)===8)new A.k3(q,d,n).$0()
else if(o){if((c&1)!==0)new A.k2(q,j).$0()}else if((c&2)!==0)new A.k1(d,q).$0()
if(g!=null)$.R=g
c=q.c
if(c instanceof A.aa){p=q.a.$ti
p=p.i("aL<2>").b(c)||!p.y[1].b(c)}else p=!1
if(p){f=q.a.b
if((c.a&24)!==0){e=r.a(f.c)
f.c=null
b=f.aW(e)
f.a=c.a&30|f.a&1
f.c=c.c
d.a=c
continue}else A.lr(c,f,!0)
return}}f=q.a.b
e=r.a(f.c)
f.c=null
b=f.aW(e)
c=q.b
p=q.c
if(!c){f.$ti.c.a(p)
f.a=8
f.c=p}else{s.a(p)
f.a=f.a&1|16
f.c=p}d.a=f
c=f}},
r_(a,b){if(t.W.b(a))return b.bw(a,t.z,t.K,t.l)
if(t.v.b(a))return b.b5(a,t.z,t.K)
throw A.i(A.kV(a,"onError",u.c))},
qX(){var s,r
for(s=$.ca;s!=null;s=$.ca){$.dd=null
r=s.b
$.ca=r
if(r==null)$.dc=null
s.a.$0()}},
r9(){$.lA=!0
try{A.qX()}finally{$.dd=null
$.lA=!1
if($.ca!=null)$.lN().$1(A.np())}},
nm(a){var s=new A.e9(a),r=$.dc
if(r==null){$.ca=$.dc=s
if(!$.lA)$.lN().$1(A.np())}else $.dc=r.b=s},
r6(a){var s,r,q,p=$.ca
if(p==null){A.nm(a)
$.dd=$.dc
return}s=new A.e9(a)
r=$.dd
if(r==null){s.b=p
$.ca=$.dd=s}else{q=r.b
s.b=q
$.dd=r.b=s
if(q==null)$.dc=s}},
tu(a,b){A.bM(a,"stream",t.K)
return new A.ej(b.i("ej<0>"))},
t3(a,b,c){return A.r5(a,b,null,c)},
r5(a,b,c,d){return $.R.ck(c,b).aC(a,d)},
r3(a,b,c,d,e){A.kq(A.aY(d),t.l.a(e))},
kq(a,b){A.r6(new A.kr(a,b))},
ks(a,b,c,d,e){var s,r
t.D.a(a)
t.u.a(b)
t.x.a(c)
e.i("0()").a(d)
r=$.R
if(r===c)return d.$0()
$.R=c
s=r
try{r=d.$0()
return r}finally{$.R=s}},
lB(a,b,c,d,e,f,g){var s,r
t.D.a(a)
t.u.a(b)
t.x.a(c)
f.i("@<0>").A(g).i("1(2)").a(d)
g.a(e)
r=$.R
if(r===c)return d.$1(e)
$.R=c
s=r
try{r=d.$1(e)
return r}finally{$.R=s}},
nj(a,b,c,d,e,f,g,h,i){var s,r
t.D.a(a)
t.u.a(b)
t.x.a(c)
g.i("@<0>").A(h).A(i).i("1(2,3)").a(d)
h.a(e)
i.a(f)
r=$.R
if(r===c)return d.$2(e,f)
$.R=c
s=r
try{r=d.$2(e,f)
return r}finally{$.R=s}},
nh(a,b,c,d,e){return e.i("0()").a(d)},
ni(a,b,c,d,e,f){return e.i("@<0>").A(f).i("1(2)").a(d)},
ng(a,b,c,d,e,f,g){return e.i("@<0>").A(f).A(g).i("1(2,3)").a(d)},
r2(a,b,c,d,e){A.aY(d)
t.gO.a(e)
return null},
nk(a,b,c,d){var s,r
t.M.a(d)
if(B.e!==c){s=B.e.gan()
r=c.gan()
d=s!==r?c.c8(d):c.bn(d,t.H)}A.nm(d)},
r1(a,b,c,d,e){t.w.a(d)
t.M.a(e)
return A.mO(d,B.e!==c?c.bn(e,t.H):e)},
r0(a,b,c,d,e){var s
t.w.a(d)
t.cB.a(e)
if(B.e!==c)e=c.c9(e,t.H,t.aF)
s=B.d.a_(d.a,1000)
return A.qg(s<0?0:s,e)},
r4(a,b,c,d){A.rX(A.j(A.h(d)))},
nf(a,b,c,d,e){var s,r,q
t.fr.a(d)
t.aK.a(e)
if(d==null)d=B.bb
s=t.X
r=A.oL(e,s,s)
s=new A.eb(c.gc_(),c.gc1(),c.gc0(),c.gbX(),c.gbY(),c.gbW(),c.gbN(),c.gc2(),c.gbL(),c.gbK(),c.gbV(),c.gbO(),c.gbh(),c,r)
q=d.a
if(q!=null)s.as=new A.O(s,q,t.ek)
return s},
jQ:function jQ(a){this.a=a},
jP:function jP(a,b,c){this.a=a
this.b=b
this.c=c},
jR:function jR(a){this.a=a},
jS:function jS(a){this.a=a},
d_:function d_(){this.c=0},
kh:function kh(a,b){this.a=a
this.b=b},
kg:function kg(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
e8:function e8(a,b){this.a=a
this.b=!1
this.$ti=b},
kk:function kk(a){this.a=a},
kl:function kl(a){this.a=a},
kt:function kt(a){this.a=a},
aC:function aC(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
bm:function bm(a,b){this.a=a
this.$ti=b},
aq:function aq(a,b){this.a=a
this.b=b},
b9:function b9(a,b,c,d,e){var _=this
_.a=null
_.b=a
_.c=b
_.d=c
_.e=d
_.$ti=e},
aa:function aa(a,b){var _=this
_.a=0
_.b=a
_.c=null
_.$ti=b},
jX:function jX(a,b){this.a=a
this.b=b},
k0:function k0(a,b){this.a=a
this.b=b},
k_:function k_(a,b){this.a=a
this.b=b},
jZ:function jZ(a,b){this.a=a
this.b=b},
jY:function jY(a,b){this.a=a
this.b=b},
k3:function k3(a,b,c){this.a=a
this.b=b
this.c=c},
k4:function k4(a,b){this.a=a
this.b=b},
k5:function k5(a){this.a=a},
k2:function k2(a,b){this.a=a
this.b=b},
k1:function k1(a,b){this.a=a
this.b=b},
e9:function e9(a){this.a=a
this.b=null},
ej:function ej(a){this.$ti=a},
O:function O(a,b,c){this.a=a
this.b=b
this.$ti=c},
c6:function c6(){},
eb:function eb(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=null
_.ax=n
_.ay=o},
jU:function jU(a,b,c){this.a=a
this.b=b
this.c=c},
jV:function jV(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jT:function jT(a,b){this.a=a
this.b=b},
ei:function ei(){},
ke:function ke(a,b,c){this.a=a
this.b=b
this.c=c},
kf:function kf(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
kd:function kd(a,b){this.a=a
this.b=b},
c7:function c7(a){this.a=a},
kr:function kr(a,b){this.a=a
this.b=b},
ep:function ep(a,b,c,d,e,f,g,h,i,j,k,l,m){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m},
oK(a,b){return new A.cO(a.i("@<0>").A(b).i("cO<1,2>"))},
mS(a,b){var s=a[b]
return s===a?null:s},
lt(a,b,c){if(c==null)a[b]=a
else a[b]=c},
ls(){var s=Object.create(null)
A.lt(s,"<non-identifier-key>",s)
delete s["<non-identifier-key>"]
return s},
oW(a,b){return new A.aM(a.i("@<0>").A(b).i("aM<1,2>"))},
bi(a,b,c){return b.i("@<0>").A(c).i("l7<1,2>").a(A.rG(a,new A.aM(b.i("@<0>").A(c).i("aM<1,2>"))))},
Y(a,b){return new A.aM(a.i("@<0>").A(b).i("aM<1,2>"))},
l8(a){return new A.ba(a.i("ba<0>"))},
H(a){return new A.ba(a.i("ba<0>"))},
l9(a,b){return b.i("mo<0>").a(A.rH(a,new A.ba(b.i("ba<0>"))))},
lu(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
bb(a,b,c){var s=new A.aA(a,b,c.i("aA<0>"))
s.c=a.e
return s},
oL(a,b,c){var s=A.oK(b,c)
a.a1(0,new A.fj(s,b,c))
return s},
l3(a,b){var s=J.E(a.a)
if(new A.bF(s,a.b,a.$ti.i("bF<1>")).l())return s.gp()
return null},
ag(a,b,c){var s=A.oW(b,c)
a.a1(0,new A.fr(s,b,c))
return s},
fs(a,b){var s,r,q=A.l8(b)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.z)(a),++r)q.m(0,b.a(a[r]))
return q},
bx(a,b){var s=A.l8(b)
s.C(0,a)
return s},
la(a){var s,r
if(A.lH(a))return"{...}"
s=new A.bC("")
try{r={}
B.b.m($.aE,a)
s.a+="{"
r.a=!0
a.a1(0,new A.fu(r,s))
s.a+="}"}finally{if(0>=$.aE.length)return A.a($.aE,-1)
$.aE.pop()}r=s.a
return r.charCodeAt(0)==0?r:r},
n3(){throw A.i(A.aH("Cannot change an unmodifiable set"))},
cO:function cO(a){var _=this
_.a=0
_.e=_.d=_.c=_.b=null
_.$ti=a},
cP:function cP(a,b){this.a=a
this.$ti=b},
cQ:function cQ(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ba:function ba(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
eg:function eg(a){this.a=a
this.c=this.b=null},
aA:function aA(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
fj:function fj(a,b,c){this.a=a
this.b=b
this.c=c},
fr:function fr(a,b,c){this.a=a
this.b=b
this.c=c},
A:function A(){},
I:function I(){},
ft:function ft(a){this.a=a},
fu:function fu(a,b){this.a=a
this.b=b},
c2:function c2(){},
d5:function d5(){},
aX:function aX(){},
cY:function cY(){},
eo:function eo(){},
cL:function cL(a,b){this.a=a
this.$ti=b},
d6:function d6(){},
qY(a,b){var s,r,q,p=null
try{p=JSON.parse(a)}catch(r){s=A.be(r)
q=A.ff(String(s),null)
throw A.i(q)}q=A.kn(p)
return q},
kn(a){var s
if(a==null)return null
if(typeof a!="object")return a
if(!Array.isArray(a))return new A.ee(a,Object.create(null))
for(s=0;s<a.length;++s)a[s]=A.kn(a[s])
return a},
mm(a,b,c){return new A.cp(a,b)},
qz(a){return a.aL()},
q7(a,b){return new A.k8(a,[],A.rB())},
q8(a,b,c){var s,r=new A.bC(""),q=A.q7(r,b)
q.b8(a)
s=r.a
return s.charCodeAt(0)==0?s:s},
ee:function ee(a,b){this.a=a
this.b=b
this.c=null},
ef:function ef(a){this.a=a},
dv:function dv(){},
dx:function dx(){},
cp:function cp(a,b){this.a=a
this.b=b},
dI:function dI(a,b){this.a=a
this.b=b},
fn:function fn(){},
fp:function fp(a){this.b=a},
fo:function fo(a){this.a=a},
k9:function k9(){},
ka:function ka(a,b){this.a=a
this.b=b},
k8:function k8(a,b,c){this.c=a
this.a=b
this.b=c},
bq(a){var s=A.fx(a,null)
if(s!=null)return s
throw A.i(A.ff(a,null))},
rE(a){var s=A.lc(a)
if(s!=null)return s
throw A.i(A.ff("Invalid double",a))},
oG(a,b){a=A.a5(a,new Error())
if(a==null)a=A.aY(a)
a.stack=b.t(0)
throw a},
aw(a,b,c,d){var s,r=J.oR(a,d)
if(a!==0&&b!=null)for(s=0;s<a;++s)r[s]=b
return r},
by(a,b,c){var s,r=A.f([],c.i("D<0>"))
for(s=J.E(a);s.l();)B.b.m(r,c.a(s.gp()))
if(b)return r
r.$flags=1
return r},
o(a,b){var s,r
if(Array.isArray(a))return A.f(a.slice(0),b.i("D<0>"))
s=A.f([],b.i("D<0>"))
for(r=J.E(a);r.l();)B.b.m(s,r.gp())
return s},
pY(a){var s
A.cF(0,"start")
s=A.o(a,t.S)
return A.p4(s)},
e(a,b,c){return new A.bw(a,A.ml(a,!1,b,c,!1,""))},
mN(a,b,c){var s=J.E(b)
if(!s.l())return a
if(c.length===0){do a+=A.j(s.gp())
while(s.l())}else{a+=A.j(s.gp())
while(s.l())a=a+c+A.j(s.gp())}return a},
pS(){return A.bp(new Error())},
me(a){if(a<-864e13||a>864e13)A.aZ(A.ah(a,-864e13,864e13,"millisecondsSinceEpoch",null))
A.bM(!1,"isUtc",t.y)
return new A.ac(a,0,!1)},
a7(a,b,c){var s=A.mt(a,b,c,0,0,0,0,0,!1)
return new A.ac(s==null?new A.dy(a,b,c,0,0,0,0,0).$0():s,0,!1)},
oD(a,b,c){var s=A.mt(a,b,c,0,0,0,0,0,!0)
return new A.ac(s==null?new A.dy(a,b,c,0,0,0,0,0).$0():s,0,!0)},
oF(a,b,c){var s="microsecond"
if(b<0||b>999)throw A.i(A.ah(b,0,999,s,null))
if(a<-864e13||a>864e13)throw A.i(A.ah(a,-864e13,864e13,"millisecondsSinceEpoch",null))
if(a===864e13&&b!==0)throw A.i(A.kV(b,s,"Time including microseconds is outside valid range"))
A.bM(c,"isUtc",t.y)
return a},
oE(a){var s=Math.abs(a),r=a<0?"-":""
if(s>=1000)return""+a
if(s>=100)return r+"0"+s
if(s>=10)return r+"00"+s
return r+"000"+s},
mf(a){if(a>=100)return""+a
if(a>=10)return"0"+a
return"00"+a},
dz(a){if(a>=10)return""+a
return"0"+a},
mg(a,b,c){return new A.ar(b+1000*c+36e8*a)},
dA(a){if(typeof a=="number"||A.ko(a)||a==null)return J.p(a)
if(typeof a=="string")return JSON.stringify(a)
return A.ms(a)},
oH(a,b){A.bM(a,"error",t.K)
A.bM(b,"stackTrace",t.l)
A.oG(a,b)},
dq(a){return new A.dp(a)},
bT(a,b){return new A.aU(!1,null,b,a)},
kV(a,b,c){return new A.aU(!0,a,b,c)},
lm(a,b){return new A.cE(null,null,!0,a,b,"Value not in range")},
ah(a,b,c,d,e){return new A.cE(b,c,!0,a,d,"Invalid value")},
pF(a,b,c,d){if(a<b||a>c)throw A.i(A.ah(a,b,c,d,null))
return a},
j0(a,b,c){if(0>a||a>c)throw A.i(A.ah(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.i(A.ah(b,a,c,"end",null))
return b}return c},
cF(a,b){if(a<0)throw A.i(A.ah(a,0,null,b,null))
return a},
fk(a,b,c,d,e){return new A.dB(b,!0,a,e,"Index out of range")},
aH(a){return new A.cM(a)},
mQ(a){return new A.e4(a)},
mG(a){return new A.c0(a)},
a4(a){return new A.dw(a)},
ff(a,b){return new A.fe(a,b)},
oQ(a,b,c){var s,r
if(A.lH(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}s=A.f([],t.s)
B.b.m($.aE,a)
try{A.qU(a,s)}finally{if(0>=$.aE.length)return A.a($.aE,-1)
$.aE.pop()}r=A.mN(b,t.hf.a(s),", ")+c
return r.charCodeAt(0)==0?r:r},
l4(a,b,c){var s,r
if(A.lH(a))return b+"..."+c
s=new A.bC(b)
B.b.m($.aE,a)
try{r=s
r.a=A.mN(r.a,a,", ")}finally{if(0>=$.aE.length)return A.a($.aE,-1)
$.aE.pop()}s.a+=c
r=s.a
return r.charCodeAt(0)==0?r:r},
qU(a,b){var s,r,q,p,o,n,m,l=a.gu(a),k=0,j=0
for(;;){if(!(k<80||j<3))break
if(!l.l())return
s=A.j(l.gp())
B.b.m(b,s)
k+=s.length+2;++j}if(!l.l()){if(j<=5)return
if(0>=b.length)return A.a(b,-1)
r=b.pop()
if(0>=b.length)return A.a(b,-1)
q=b.pop()}else{p=l.gp();++j
if(!l.l()){if(j<=4){B.b.m(b,A.j(p))
return}r=A.j(p)
if(0>=b.length)return A.a(b,-1)
q=b.pop()
k+=r.length+2}else{o=l.gp();++j
for(;l.l();p=o,o=n){n=l.gp();++j
if(j>100){for(;;){if(!(k>75&&j>3))break
if(0>=b.length)return A.a(b,-1)
k-=b.pop().length+2;--j}B.b.m(b,"...")
return}}q=A.j(p)
r=A.j(o)
k+=r.length+q.length+4}}if(j>b.length+2){k+=5
m="..."}else m=null
for(;;){if(!(k>80&&b.length>3))break
if(0>=b.length)return A.a(b,-1)
k-=b.pop().length+2
if(m==null){k+=5
m="..."}}if(m!=null)B.b.m(b,m)
B.b.m(b,q)
B.b.m(b,r)},
mp(a,b,c,d){var s
if(B.i===c){s=B.d.gM(a)
b=J.aT(b)
return A.lq(A.bk(A.bk($.kT(),s),b))}if(B.i===d){s=B.d.gM(a)
b=J.aT(b)
c=J.aT(c)
return A.lq(A.bk(A.bk(A.bk($.kT(),s),b),c))}s=B.d.gM(a)
b=J.aT(b)
c=J.aT(c)
d=J.aT(d)
d=A.lq(A.bk(A.bk(A.bk(A.bk($.kT(),s),b),c),d))
return d},
dy:function dy(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
ac:function ac(a,b,c){this.a=a
this.b=b
this.c=c},
ar:function ar(a){this.a=a},
Q:function Q(){},
dp:function dp(a){this.a=a},
b7:function b7(){},
aU:function aU(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
cE:function cE(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
dB:function dB(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
cM:function cM(a){this.a=a},
e4:function e4(a){this.a=a},
c0:function c0(a){this.a=a},
dw:function dw(a){this.a=a},
dS:function dS(){},
cJ:function cJ(){},
jW:function jW(a){this.a=a},
fe:function fe(a,b){this.a=a
this.b=b},
d:function d(){},
T:function T(a,b,c){this.a=a
this.b=b
this.$ti=c},
ad:function ad(){},
k:function k(){},
em:function em(){},
e1:function e1(){this.b=this.a=0},
dZ:function dZ(a){var _=this
_.a=a
_.c=_.b=0
_.d=-1},
bC:function bC(a){this.a=a},
mi(a,b){var s,r=v.G.Promise,q=new A.fi(a)
if(typeof q=="function")A.aZ(A.bT("Attempting to rewrap a JS function.",null))
s=function(c,d){return function(e,f){return c(d,e,f,arguments.length)}}(A.qx,q)
s[$.kR()]=q
return A.n6(new r(s))},
fi:function fi(a){this.a=a},
fg:function fg(a){this.a=a},
fh:function fh(a){this.a=a},
t2(a,b){var s,r,q,p,o,n,m,l,k=A.H(t.N),j=B.a.k(a).toLowerCase()
for(s=$.o2(),s=new A.a8(s,A.r(s).i("a8<1,2>")).gu(0);s.l();){r=s.d
q=r.a
if(!A.P(j,q,0))q=A.P(q,j,0)
else q=!0
if(q){k.C(0,r.b)
break}}for(s=b.length,q=t.s,p=0;p<b.length;b.length===s||(0,A.z)(b),++p){o=B.a.k(b[p])
if(o.length===0)continue
n=B.a.a3(o,A.e("\\s+",!0,!1))
m=n.length
if(m!==0){if(0>=m)return A.a(n,0)
l=B.a.k(n[0])
if(!B.b.h(A.f(["\u0639\u0631\u0636","\u0643\u064a\u0633","\u0639\u0644\u0628\u0629","\u0628\u0627\u0643\u064a\u062a","\u0643\u0631\u062a\u0648\u0646\u0629","\u0632\u062c\u0627\u062c\u0629","\u0628\u0631\u0637\u0645\u0627\u0646","\u0639\u0628\u0648\u0629","\u0642\u0637\u0639\u0629","\u0645\u0646\u062a\u062c","\u0645\u0646\u062a\u062c\u0627\u062a"],q),l))if(l.length>=3&&!k.v(0,new A.kP(l)))k.m(0,l)}}s=A.o(k,k.$ti.c)
return s},
kP:function kP(a){this.a=a},
cA(a){return J.dm(a,new A.fE())},
p9(a){var s,r,q,p,o,n=A.f([],t.gE)
for(s=J.E(a),r=t.N;s.l();){q=s.gp()
p=B.a.k(q.gbm())
o=q.gaI()
o=o==null?null:B.a.k(o)
n.push(A.bi(["barcode",p,"name",o==null?"":o],r,r))}return n},
cz(a,b){var s=0,r=A.de(t.L),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c
var $async$cz=A.dg(function(a0,a1){if(a0===1){o.push(a1)
s=p}for(;;)switch(s){case 0:if(!A.cA(a)){q=a
s=1
break}n=A.p9(b)
k=n
j=A.x(k)
i=new A.C(k,j.i("c(1)").a(new A.fD()),j.i("C<1,c>")).I(0,"\x02")
j=t.N
k=A.H(j)
for(h=J.E(a);h.l();){g=h.gp().dy
if(g!=null)k.m(0,g.y)}if(k.h(0,""))throw A.i(B.n)
f=A.Y(j,t.gI)
k=A.bb(k,k.r,k.$ti.c),j=k.$ti.c
case 3:if(!k.l()){s=4
break}h=k.d
m=h==null?j.a(h):h
e=A.j(m)+"\x03"+i
l=$.fC.j(0,e)
s=l==null?5:6
break
case 5:p=8
s=11
return A.c8(A.lE(m,n),$async$cz)
case 11:l=a1
p=2
s=10
break
case 8:p=7
c=o.pop()
throw A.i(B.n)
s=10
break
case 7:s=2
break
case 10:if($.fC.a>20)$.fC.av(0)
$.fC.q(0,e,l)
case 6:f.C(0,l)
s=3
break
case 4:q=A.p8(a,f)
s=1
break
case 1:return A.d9(q,r)
case 2:return A.d8(o.at(-1),r)}})
return A.da($async$cz,r)},
p8(a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=A.f([],t.n)
for(s=J.E(a7),r=t.bk;s.l();){q=s.gp()
p=q.dy
if(p==null)a6.push(q)
else{o=q.a
n=o+"|"+p.a
a8.j(0,n)
a8.j(0,n)
r.a(B.f)
n=q.b
m=q.c
l=q.d
k=q.e
j=q.f
i=q.r
h=q.w
g=q.x
f=q.y
e=q.at
d=q.ax
c=q.ay
b=q.ch
a=q.CW
a0=q.cx
a1=q.cy
a2=q.db
a3=q.dx
a4=q.fr
a5=q.fx
q=q.fy
a6.push(new A.U(o,n,m,l,k,j,i,h,g,f,B.f,B.f,B.f,e,d,c,b,a,a0,a1,a2,a3,p,a4,a5,q))}}return a6},
fJ:function fJ(){},
fE:function fE(){},
fD:function fD(){},
h4(a){var s,r,q,p,o,n,m,l,k=A.H(t.N)
for(s=J.E(a);s.l();){r=s.gp()
for(q=r.y,p=q.length,o=0;o<q.length;q.length===p||(0,A.z)(q),++o){n=B.a.k(q[o])
if(n.length!==0)k.m(0,n)}q=B.a.k(r.c)
if(q.length!==0)k.m(0,q)
q=B.a.k(r.b)
if(q.length!==0)k.m(0,q)
q=r.dy
m=q!=null?q.r:r.as
for(r=m.length,o=0;o<m.length;m.length===r||(0,A.z)(m),++o){l=B.a.k(m[o]).split(" ")
if(l.length!==0&&B.b.gE(l).length>=3)k.m(0,B.b.gE(l))}}return k},
py(a7,a8,a9,b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=J.V(b1)
if(a6.gJ(b1))return null
s=b2!=null
r=s&&b2.ch.length!==0?b2.ch:a9
q=s&&b2.cx.length!==0?b2.cx:b0
p=s&&b2.cy.length!==0?b2.cy:a8
o=s&&J.ap(b2.f)?b2.f:a7
n=B.a.k(r)
if(n.length!==0){m=A.l3(a6.X(b1,new A.iE(n.toLowerCase())),t.p)
if(m!=null)return m}if(B.a.k(q).length!==0){m=A.l3(a6.X(b1,new A.iF(A.y(q))),t.p)
if(m!=null)return m}if(B.a.k(p).length!==0){m=A.l3(a6.X(b1,new A.iG(A.y(p))),t.p)
if(m!=null)return m}n=J.V(o)
if(n.gS(o)){l=A.Y(t.p,t.S)
k=A.h4(b1)
for(j=a6.gu(b1),i=t.N;j.l();){h=j.gp()
g=h.e
f=!0
if(g!=="by_spend")if(g!=="combo_spend")f=g!=="by_quantity"&&h.f>0
if(f){if(g!=="combo_spend")g=h.x==="AND"&&h.y.length>1
else g=!0
if(g&&h.y.length!==0){e=A.H(i)
for(g=n.gu(o),f=h.y;g.l();){d=A.y(g.gp().a)
for(c=f.length,b=0;b<f.length;f.length===c||(0,A.z)(f),++b){a=f[b]
a0=A.y(a)
if(A.P(d,a0,0))e.m(0,a)}}if(!B.b.ag(f,new A.iH(e)))continue}for(g=n.gu(o),f=h.c,a1=0,a2=0;g.l();){c=g.gp()
if(A.az(c,f,h,k,b1,!0)){a1+=c.gaX();++a2}}if(a2>0){g=h.f
g=g>0&&a1>=g}else g=!1
if(g)l.q(0,h,B.c.D(h.f)*100+a2)}else{for(g=n.gu(o),f=h.c,a3=0,a2=0;g.l();){c=g.gp()
if(A.az(c,f,h,k,b1,!0)){a3+=A.cC(c);++a2}}if(a2>0&&a3>=h.d)l.q(0,h,h.d*100+a2)}}if(l.a!==0){a6=l.$ti.i("a8<1,2>")
a4=A.o(new A.a8(l,a6),a6.i("d.E"))
B.b.a2(a4,new A.iI())
return B.b.gE(a4).a}}if(s&&b2.c>0){a6=a6.X(b1,new A.iJ(b2))
a5=A.o(a6,a6.$ti.i("d.E"))
B.b.a2(a5,new A.iK())
if(a5.length!==0)return B.b.gE(a5)}return null},
pA(a,b,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=A.py(B.l,"","","",b,a0)
if(c==null)return null
s=a0==null
r=!s
q=r&&J.ap(a0.f)?a0.f:B.l
p=A.h4(b)
o=J.V(q)
n=0
if(o.gS(q))for(r=o.gu(q),o=c.c,m=0;r.l();){l=r.gp()
if(A.az(l,o,c,p,b,!0)){n+=A.cC(l)
m+=l.gaX()}}else m=r&&a0.c>0&&c.gO()?a0.c:0
d.a=1
if(c.gO()){k=c.gU()>0?c.gU():c.f
if(k>0&&m>=k)if(a){j=c.f
j=j>0?j:k
i=j>0?B.c.aq(m,j):1
d.a=i
if(i<1)d.a=1}else d.a=1}else{r=c.d
if(r>0&&n>=r)if(a){i=B.d.aq(n,r)
d.a=i
if(i<1)d.a=1}}if(c.gW()>0)h=c.gW()
else{r=c.ay
if(r>0)h=r
else{s=s?null:a0.db
if(s==null)s=0
h=s}}g=h*d.a
s=c.cy
r=A.x(s)
o=r.i("C<1,S>")
A.o(new A.C(s,r.i("S(1)").a(new A.iD(d)),o),o.i("w.E"))
s=d.a
if(s>1)if(c.at==="voucher"||h>0){f=g===B.c.aB(g)?B.c.D(g):g
s=d.a
e=""+s+" \xd7 "+c.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f)+" \u062c\u0646\u064a\u0647)"}else e=""+s+" \xd7 "+c.ax
else e=c.ax
return new A.F(c,s,n>0?n:c.d,g,e,B.f,0)},
pk(b5,b6,b7,b8,b9,c0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=J.bR(b7,new A.hn()),b4=A.o(b3,b3.$ti.i("d.E"))
B.b.a2(b4,new A.ho())
b3=t.S
s=A.H(b3)
r=A.f([],t.s)
q=t.i
p=A.Y(b3,q)
for(b3=J.V(b8),o=0;o<b3.gn(b8);++o){n=c0.j(0,o)
if(n==null)n=0
if(n<=0)continue
m=b3.j(b8,o)
if(!B.b.v(b4,new A.hp(m,b6,b9)))continue
l=A.cC(m)
k=m.gbu()
p.q(0,o,l>0?k*(n/l):k)
s.m(0,o)
B.b.m(r,m.a)}j=A.f([],t.q)
i=p.$ti
h=new A.al(p,i.i("al<2>")).V(0,0,new A.hq(),q)
for(q=b4.length,g=!b5,i=i.i("b4<1,2>"),f=t.Y,e=0;e<b4.length;b4.length===q||(0,A.z)(b4),++e){d=b4[e]
c={}
b=d.f
if(!(b>0)){a=d.e
if(a!=="by_spend")a=a==="combo_spend"
else a=!0
b=a?B.c.au(b-d.w,0,1/0):0}if(b<=0)continue
a0=A.f([],f)
for(a=new A.b4(p,p.r,p.e,i),a1=d.c,a2=0;a.l();){a3=a.d
a4=a3.b
if(a4<=0)continue
a5=a3.a
m=b3.j(b8,a5)
if(!(A.io(m,d)&&A.az(m,a1,d,b6,b9,!1)))continue
a2+=a4
B.b.m(a0,a5)}a6=b5?B.c.aq(a2,b):0
c.a=a6
if(g&&a2+d.w>=b)a=c.a=1
else{a=!1
if(b5)if(a6<1){a=d.w
a=a>0&&a2+a>=b}if(a){c.a=1
a=1}else a=a6}if(a<1)continue
a7=b*a
for(a=a0.length,a8=0;a8<a0.length;a0.length===a||(0,A.z)(a0),++a8){a9=a0[a8]
if(a7<=0)break
b0=p.j(0,a9)
if(b0==null)b0=0
if(b0<=0)continue
b1=Math.min(b0,a7)
p.q(0,a9,b0-b1)
a7-=b1}if(d.gW()>0)b2=d.gW()
else{a=d.ay
b2=a>0?a:0}a=d.cy
a1=A.x(a)
a4=a1.i("C<1,S>")
A.o(new A.C(a,a1.i("S(1)").a(new A.hr(c)),a4),a4.i("w.E"))
a=c.a
B.b.m(j,new A.F(d,a,a,b2*a,A.my(d,a,b2),r,h))
if(g)break}return new A.cX(s,j)},
lj(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l={},k=new A.iC(f,c,a,b,g)
l.a=null
if(d==null)l.a=0
else{if(A.et(g)!=="consuming"&&A.mB(e))s=d>1?d:0
else s=a&&d>0?d:0
l.a=s}r=new A.iy(l)
l.b=r.$1(k.$1(e))
r=new A.iB(l,r)
if(A.et(g)!=="consuming"){q=f!=null&&J.ap(f.f)?f.f:c
p=A.pD(q,e)
if(p.gS(p)){o=J.bR(e,new A.iz(p))
o=A.o(o,o.$ti.i("d.E"))
r.$1(k.$1(o))}n=A.px(q,e)
if(n.gS(n)){m=A.pC(q,e,n)
if(m.a!==0){r.$1(k.$2$generalAcceptedLines(e,n))
o=J.bR(e,new A.iA(m))
o=A.o(o,o.$ti.i("d.E"))
r.$1(k.$1(o))}}}return l.b},
pD(a,b){var s,r,q=new A.iY(),p=J.ab(b),o=p.X(b,new A.iW(q)),n=A.o(o,o.$ti.i("d.E"))
if(n.length===0)return B.k
s=A.H(t.N)
for(p=p.gu(b),o=J.ab(a);p.l();){r=p.gp()
if(!q.$1(r)||B.b.h(n,r))continue
if(o.v(a,new A.iX(r,b,n)))s.m(0,r.a)}return s},
pg(a){var s
t.p.a(a)
s=!1
if(!a.ga6())if(a.gO()||a.e==="by_spend")if(A.bz(a))s=!(a.fx==null&&a.fr===!1&&a.gah())
return s},
mC(a){var s
t.p.a(a)
if(!a.ga6())s=(a.gO()||a.e==="by_spend")&&a.gah()&&!A.bz(a)
else s=!1
return s},
mA(a){var s=a.d?1:0
return""+s+"|"+B.a.k(a.e)+"|"+A.y(a.a)},
px(a,b){var s,r,q=J.ab(b),p=q.X(b,A.rZ()),o=A.o(p,p.$ti.i("d.E"))
if(o.length===0||!q.v(b,A.t0()))return B.k
s=A.H(t.N)
for(q=J.E(a);q.l();){p=q.gp()
if(!p.d)continue
r="1|"+B.a.k(p.e)+"|"+A.y(p.a)
if(s.h(0,r))continue
if(B.b.v(o,new A.iu(p,b)))s.m(0,r)}return s},
pC(a,b,c){var s,r,q,p,o,n,m,l,k=A.H(t.N)
for(s=J.E(b),r=J.ab(a);s.l();){q=s.gp()
p=q.e
o=p!=="combo_spend"
if(o)n=q.x==="AND"&&q.y.length>1
else n=!0
m=!1
if(!n){n=p==="by_spend"
l=!0
if(!n)if(o)p=p!=="by_quantity"&&q.f>0
else p=l
else p=l
if(p||n)p=(q.gao()>0||q.gb2()>0)&&!A.bz(q)
else p=m}else p=m
if(!p)continue
if(r.v(a,new A.iQ(c,q,b)))k.m(0,q.a)}return k},
lk(a){return J.o7(a,0,new A.iL(),t.i)},
lh(a){var s,r,q,p,o,n,m
for(s=a.a,r=s.cy,q=r.length,p=0,o=0;o<q;++o){n=r[o].d
if(n>p)p=n}for(r=s.dx,q=r.length,o=0;o<q;++o){m=r[o]
if(m.gbt()>p)p=m.gbt()}if(p>0)return p
r=s.ay
if(r>0)return r
return s.gW()>0?s.gW():0},
io(a,b){var s,r,q,p,o,n,m=B.a.k(a.e)
if(m.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.v(s,new A.ip(m)))return!0
if(B.b.v(s,new A.iq(m)))return!0}r=A.y(a.a)
if(r.length===0)return!1
if(B.b.v(b.as,new A.ir(r)))return!0
if(A.li(a,b,null))return!0
if(b.fx==null&&b.fr===!1&&b.gah())return!1
s=A.o(b.y,t.N)
q=B.a.k(b.c)
if(q.length!==0&&B.a.a3(q,A.e("\\s+",!0,!1)).length<=3)s.push(q)
for(q=s.length,p=0;p<s.length;s.length===q||(0,A.z)(s),++p){o=A.y(s[p])
if(o.length>=3)n=A.P(r,o,0)
else n=!1
if(n)return!0}return!1},
pw(a){t.p.a(a)
return a.e!=="by_quantity"&&a.f>0},
pE(a,b,c){var s,r,q=J.ab(a),p=q.V(a,0,new A.iZ(),t.i),o=J.bR(b,A.nw()),n=A.o(o,o.$ti.i("d.E"))
o=c==="consuming"
if(o&&n.length===0)return new A.c5(0,p)
for(q=q.gu(a),s=0;q.l();){r=q.gp()
if(o?B.b.v(n,new A.j_(r)):r.d)s+=r.gbu()}return new A.c5(s,p)},
pr(a,b){var s,r,q=J.bR(b,new A.ia()),p=A.o(q,q.$ti.i("d.E"))
if(p.length===0)return a
q=A.f([],t.c)
for(s=J.E(a);s.l();){r=s.gp()
if(r.d&&!B.b.v(p,new A.ib(r)))q.push(r.af(!1))
else q.push(r)}return q},
my(a,b,c){var s,r
if(b<=1)return a.ax
if(a.at==="voucher"||c>0){s=c*b
r=s===B.c.aB(s)?B.c.D(s):s
return""+b+" \xd7 "+a.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(r)+" \u062c\u0646\u064a\u0647)"}return""+b+" \xd7 "+a.ax},
po(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=J.V(a)
if(g.gJ(a))return a
s=c>0?c:0
if(s<=0)return a
if(g.V(a,0,new A.i7(),t.S)<=s)return a
r=A.by(a,!0,t.E)
B.b.a2(r,new A.i8())
q=A.f([],t.q)
for(g=r.length,p=s,o=0;o<r.length;r.length===g||(0,A.z)(r),++o){n=r[o]
if(p<=0)break
m=n.b
m=m>0?m:1
if(m<=p){B.b.m(q,n)
p-=m
continue}l=n.a
if(l.gW()>0)k=l.gW()
else{j=l.ay
k=j>0?j:0}j=l.cy
i=A.x(j)
h=i.i("C<1,S>")
A.o(new A.C(j,i.i("S(1)").a(new A.i9(p)),h),h.i("w.E"))
B.b.m(q,new A.F(l,p,n.c,k*p,A.my(l,p,k),n.r,n.w))
p-=p}return q},
pj(a,b,c,d,e,f,g){var s,r=new A.hd(d,f,c,e,a,b,g),q=A.mu()
if(q==null||J.dn(e))return r.$0()
s=f!=null&&J.ap(f.f)?f.f:c
if(J.dn(s))return r.$0()
return q.cW(A.pz(a,b,s,d,f,g),e,r)},
pz(a,b,c,d,e,f){var s,r,q,p,o,n,m=null,l=a?"M1":"M0"
l=l+(b?"C1":"C0")+"|"+f
if(d!=null){s=A.o(d,A.r(d).c)
B.b.ak(s)
l=l+"|G"+B.h.a9(s,m)}l=e==null?l+"|R-":l+"|R"+A.j(e.c)+"|"+B.h.a9(e.ch,m)+B.h.a9(e.CW,m)
for(s=J.E(c);s.l();l=r){r=s.gp()
q=B.h.a9(r.a,m)
p=r.b
o=r.c
n=r.d?1:0
r=l+"|P"+q+","+A.j(p)+","+o+","+n+","+B.h.a9(r.e,m)+","+A.j(r.f)+","+A.j(r.r)+","+A.j(r.w)}return l.charCodeAt(0)==0?l:l},
pi(g7,g8,g9,h0,h1,h2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6=J.V(h0)
if(g6.gJ(h0))return A.f([],t.q)
s=h1!=null
r=s&&J.ap(h1.f)?h1.f:g9
q=t.N
p=A.H(q)
if(s){o=h1.CW
if(o.length!==0)p.C(0,o)
o=B.a.k(h1.ch)
if(o.length!==0)p.m(0,o)}o=J.V(r)
if(o.gJ(r)){n=A.pA(g7,h0,h1)
g6=t.q
return n!=null?A.f([n],g6):A.f([],g6)}m=A.Y(q,t.L)
l=t.S
k=A.Y(q,l)
for(j=g6.gu(h0);j.l();){i=A.i2(j.gp())
if(i!=null){h=k.j(0,i)
k.q(0,i,(h==null?0:h)+1)}}for(g6=g6.gu(h0);g6.l();){j=g6.gp()
g=A.mw(j)
f=A.i2(j)
h=f==null
if(!h){e=k.j(0,f)
d=(e==null?0:e)>1}else d=!1
if(d)c=f
else if(A.P(g,"_family",0))c=g
else{h=h?g:f
c=h}J.o3(m.aJ(c,new A.he()),j)}b=A.f([],t.q)
a=A.H(q)
a0=A.h4(h0)
a1=A.Y(l,l)
for(a2=0;a2<o.gn(r);++a2)a1.q(0,a2,A.cC(o.j(r,a2)))
for(g6=new A.as(m,m.r,m.e,m.$ti.i("as<2>")),j=t.Y,h=t.s,e=t.p;g6.l();){a3=g6.d
a4=J.ab(a3)
a5=a4.v(a3,new A.hf())
if(a5&&A.et(h2)==="consuming"){a6=A.pk(g7,a0,a3,r,h0,a1)
B.b.C(b,a6.b)
for(a3=a6.a,a4=A.r(a3),a7=new A.aA(a3,a3.r,a4.i("aA<1>")),a7.c=a3.e,a4=a4.c;a7.l();){a3=a7.d
a1.q(0,a3==null?a4.a(a3):a3,0)}continue}if(a5){a8=A.by(a3,!0,e)
B.b.a2(a8,new A.hg())
a9=a4.X(a3,new A.hh()).gn(0)>1
if(a9){b0=A.by(a3,!0,e)
B.b.a2(b0,new A.hi())}else{b0=A.by(a3,!0,e)
B.b.a2(b0,A.t_())}b1=A.H(l)
for(a3=b0.length,a4=!a9,b2=null,b3=null,b4=0;b4<b0.length;b0.length===a3||(0,A.z)(b0),++b4){b5=b0[b4]
a7=b3==null
b6=!a7
if(b6&&b5.f>=b3)continue
b7=b5.e
b8=b7!=="combo_spend"
if(b8)b9=b5.x==="AND"&&b5.y.length>1
else b9=!0
if(b9&&b5.y.length!==0){c0=A.H(q)
for(b9=b5.y,c1=b5.Q,c2=b5.as,c3=b5.dy,c4=c3!=null,a2=0;a2<o.gn(r);++a2){c5=o.j(r,a2)
c6=a1.j(0,a2)
if((c6==null?0:c6)>0){c7=A.y(c5.a)
for(c8=b9.length,c9=c5.e,d0=c9.length!==0,d1=0;d1<b9.length;b9.length===c8||(0,A.z)(b9),++d1){d2=b9[d1]
d3=A.y(d2)
d4=d0&&B.b.h(c1,B.a.k(c9))
if(A.P(c7,d3,0)||d4)if(A.P(c7,d3,0)||A.bj(c7,b9).h(0,d3))c0.m(0,d2)
else if(d4){if(c4){d5=B.b.h(c3.x,d2)
if(d5)c0.m(0,d2)}else{d6=c2.length
d7=0
for(;;){if(!(d7<c2.length)){d5=!1
break}d8=A.y(c2[d7])
if(A.P(d8,d3,0)){c0.m(0,d2)
d5=!0
break}c2.length===d6||(0,A.z)(c2);++d7}}if(!d5)if(!A.P(c7,"\u0633\u064a\u062c",0))d6=A.P(c7,"\u0643\u0644\u0648\u0633",0)||d3.length<=4
else d6=!0
else d6=!1
if(d6)c0.m(0,d2)}}}}if(!B.b.ag(b9,new A.hj(c0)))continue}d9=A.f([],j)
for(b9=b5.c,e0=0,e1=0,a2=0;a2<o.gn(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.az(c5,b9,b5,a0,h0,!0)){e3=A.cC(c5)
e4=c5.gaX()
e0+=e3>0?e4*(e2/e3):e4
e1+=e2
B.b.m(d9,a2)}}b9=!1
if(g8)if(s){b9=h1.c
b9=b9>0&&e0>b9}if(b9)e0=h1.c
if(b2!=null&&e0>b2)e0=b2
b9=b5.a
c1=B.b.gE(a8).a!==b9
e5=!1
if(c1)if(a4){c2=!0
if(b7!=="by_spend")if(b8)c2=b7!=="by_quantity"&&b5.f>0
if(c2){c2=b5.r
c2=c2!=null&&c2>b5.f}else c2=!1
if(c2){c2=b5.r
c2=c2!=null&&c2>b5.f}else c2=e5
e5=c2}else e5=!0
c2=!0
if(b7!=="by_spend")if(b8)b7=b7!=="by_quantity"&&b5.f>0
else b7=c2
else b7=c2
e6=b7?B.c.au(b5.f-b5.w,0,1/0):0
e7=e6>0&&e0>=e6
e8=!0
if(c1)if(a7){b7=b5.r
b7=b7==null||b7<=0||b7<=b5.f||e0<=b7+b5.w
e8=b7}if(e7&&e8){e9={}
e9.a=1
b7=1
if(!a7||e5)a7=b7
else if(g7){f0=b5.f
f0=f0>0?f0:e6
a7=b5.w
a7=a7>0?a7:0
f1=f0>0?B.c.aq(e0+a7,f0):1
e9.a=f1
if(f1<1){e9.a=1
a7=b7}else a7=f1}else a7=b7
f2=b5.f
f3=f2>0?f2:e6
b2=B.c.au(e0-(e5&&a4?e0:f3*a7),0,1/0)
b1.C(0,d9)
if(b5.gW()>0)f4=b5.gW()
else{b7=b5.ay
f4=b7>0?b7:0}f5=f4*a7
a7=b5.cy
b7=A.x(a7)
b8=b7.i("C<1,S>")
A.o(new A.C(a7,b7.i("S(1)").a(new A.hk(e9)),b8),b8.i("w.E"))
a7=e9.a
if(a7>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aB(f5)?B.c.D(f5):f5
f7=""+e9.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a7+" \xd7 "+b5.ax
else f7=b5.ax
a.m(0,b9)
f8=A.f([],h)
for(a7=d9.length,d1=0;d1<d9.length;d9.length===a7||(0,A.z)(d9),++d1)B.b.m(f8,o.j(r,d9[d1]).a)
B.b.m(b,new A.F(b5,e9.a,e1,f5,f7,f8,e0))
if(a9){if(b6)break
b3=f2}if(b2<=0)break}}for(a3=b1.$ti,a4=new A.aA(b1,b1.r,a3.i("aA<1>")),a4.c=b1.e,a3=a3.c;a4.l();){a7=a4.d
a1.q(0,a7==null?a3.a(a7):a7,0)}}else{b0=A.by(a3,!0,e)
B.b.a2(b0,new A.hl())
for(a3=b0.length,b4=0;b4<b0.length;b0.length===a3||(0,A.z)(b0),++b4){b5=b0[b4]
d9=A.f([],j)
for(a4=b5.c,f9=0,a2=0;a2<o.gn(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.az(c5,a4,b5,a0,h0,!0)){f9+=e2
B.b.m(d9,a2)}}a4=b5.d
if(a4>0&&f9>=a4){g0={}
g0.a=1
a7=1
if(g7){f1=g0.a=B.d.aq(f9,a4)
if(f1<1)g0.a=1
else a7=f1}g1=a7*a4
for(a4=d9.length,g2=g1,d1=0;d1<d9.length;d9.length===a4||(0,A.z)(d9),++d1){g3=d9[d1]
if(g2<=0)break
g4=a1.j(0,g3)
if(g4==null)g4=0
g5=Math.min(g4,g2)
a1.q(0,g3,g4-g5)
g2-=g5}if(b5.gW()>0)f4=b5.gW()
else{a4=b5.ay
f4=a4>0?a4:0}f5=f4*g0.a
a4=b5.cy
a7=A.x(a4)
b7=a7.i("C<1,S>")
A.o(new A.C(a4,a7.i("S(1)").a(new A.hm(g0)),b7),b7.i("w.E"))
a4=g0.a
if(a4>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aB(f5)?B.c.D(f5):f5
f7=""+g0.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a4+" \xd7 "+b5.ax
else f7=b5.ax
a.m(0,b5.a)
f8=A.f([],h)
for(a4=d9.length,d1=0;d1<d9.length;d9.length===a4||(0,A.z)(d9),++d1)B.b.m(f8,o.j(r,d9[d1]).a)
B.b.m(b,new A.F(b5,g0.a,g1,f5,f7,f8,0))}}}}return b},
cC(a){var s,r,q,p,o,n,m,l,k,j,i=a.c
i=i>0?i:1
s=A.y(a.a)
r=B.a.k(a.e)
if(r.length!==0&&B.aL.h(0,r))return i*2
q=A.e("\\b(\u0634\u0631\u0646\u0643|\u062f\u0628\u0644|\u0645\u0632\u062f\u0648\u062c|\u0628\u0627\u0646\u062f\u0644|\u0628\u0646\u062f\u0644|\u062a\u0648\u064a\u0646|2\\s*\u0642\u0637\u0639\u0629|2\\s*\u0642\u0637\u0639|2\\s*\u0642|2x|2\\*)\\b",!0,!1)
p=q.b.test(s)
if(B.a.h(s,"\u0634\u0627\u0645\u0628\u0648")||B.a.h(s,"shampoo"))o=B.a.h(s,"\u0628\u0644\u0633\u0645")||B.a.h(s,"conditioner")
else o=!1
if(p||o)return i*2
q=A.e("(600\\s*\u0645[\u0644|\u0644\u064a]|700\\s*\u0645[\u0644|\u0644\u064a]|900\\s*\u0645[\u0644|\u0644\u064a]|1000\\s*\u0645[\u0644|\u0644\u064a]|1\\s*\u0644\u062a?\u0631|600\\s*ml|700\\s*ml|900\\s*ml|1000\\s*ml|1\\s*l|\u0666\u0660\u0660\\s*\u0645\u0644|\u0667\u0660\u0660\\s*\u0645\u0644|\u0669\u0660\u0660\\s*\u0645\u0644|\u0666\u0660\u0660\\s*\u0645|\u0667\u0660\u0660\\s*\u0645|\u0669\u0660\u0660\\s*\u0645)",!1,!1)
if(q.b.test(s))return i
n=B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(s,"tresemme")
m=a.f
if(m==null)m=a.b
if(n){l=!0
if(!(m>=240)){q=a.b
if(!(q>=240))q=q>=220&&a.r>=30
else q=l
l=q}}else l=!1
if(B.a.h(s,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(s,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(s,"\u0635\u0646\u0633\u0644\u0643")||B.a.h(s,"sunsilk")){k=!0
if(!(m>=170)){q=a.b
if(!(q>=170))q=q>=160&&a.r>=20
else q=k
k=q}}else k=!1
if(B.a.h(s,"\u0627\u0633\u0628\u0631\u0627\u064a")||B.a.h(s,"\u0627\u0643\u0633")||B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")){j=!0
if(!(m>=240)){q=a.b
if(!(q>=240))q=q>=220&&a.r>=30
else q=j
j=q}}else j=!1
if(j||l||k)return i*2
return i},
mx(a){var s,r=A.r(a),q=r.i("b1<1,c>"),p=q.i("u<d.E>"),o=A.bx(new A.u(new A.b1(a,r.i("c(1)").a(new A.ha()),q),q.i("l(d.E)").a(new A.hb()),p),p.i("d.E"))
p=A.r(o)
q=p.i("u<1>")
s=A.bx(new A.u(o,p.i("l(1)").a(new A.hc()),q),q.i("d.E"))
return s.a!==0?s:o},
dW(a){var s,r,q=A.y(a),p=A.e("(?:\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0643\u0648\u0628\u0648\u0646|\u062e\u0635\u0645|\u0645\u0628\u0644\u063a|voucher|\u0643\u0627\u0634 \u0628\u0627\u0643|\u0643\u0627\u0634)\\s*\\d+",!0,!1)
q=A.n(q,p,"")
p=A.e("\\d+\\s*(?:\u062c\\.\u0645|\u062c\\s*\\.\\s*\u0645|\u062c\u0646\u064a\u0647|\u062c\u0646\u064a\u0647\u0627|\u062c|egp|le)\\b",!0,!1)
q=A.n(q,p,"")
s=$.nI().G(q)
if(s!=null){p=s.b
if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
return A.fx(p,null)}r=$.nJ().G(q)
if(r!=null){p=r.b
if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
return A.fx(p,null)}return null},
lf(a,b){var s,r,q,p=a!=null
if(p)s=a.e==="by_spend"||a.f>0
else s=!1
if(s)return null
s=A.e("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)[^\\)]*\\)",!0,!1)
r=A.dW(A.n(b,s,""))
if(r!=null)return r
if(p&&a.b.length!==0){q=A.y(B.b.gE(B.a.a3(a.b,A.e("(?:->|=>|\u2192|\u0627\u062d\u0635\u0644|\u0648\u0627\u062d\u0635\u0644|\u0627\u0643\u0633\u0628|\u0648\u0627\u0643\u0633\u0628|\u0647\u062f\u064a\u0647|\u0647\u062f\u064a\u0629|\u0645\u062c\u0627\u0646\u0627|\u0645\u062c\u0627\u0646\u0627\u064b|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0643\u0648\u0628\u0648\u0646|voucher)",!0,!1))))
p=A.e("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*\\d{2,4}\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1)
return A.dW(A.n(q,p,""))}return null},
pd(a,b){var s=a==null?null:a.b,r=A.y((s==null?"":s)+" "+b),q=A.e("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*(\\d{2,4})\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1).G(r)
if(q!=null){s=q.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString
return A.fx(s,null)}return null},
bj(a,b){var s,r,q=A.y(a),p=t.N,o=A.H(p),n=J.V(b),m=n.gS(b)
if(m){m=A.bx(B.m,p)
m.C(0,n.ac(b,new A.h7(),p).X(0,new A.h8()))
s=m}else s=B.m
for(p=s.gu(s),n=t.s;p.l();){r=A.y(p.gp())
if(r.length===0)continue
if(r==="\u0627\u0643\u0633"||r==="axe"){if(B.b.v(A.f(q.split(" "),n),new A.h9()))o.m(0,r)}else if(A.P(q,r,0))o.m(0,r)}return o},
bz(a){var s
if(a.fx!=null)return!0
if(!A.lg(a))return!0
s=A.y(a.b)+" "+A.y(a.c)
if(B.b.v(B.a0,new A.is(s)))return!0
return B.A.v(0,new A.it(s))},
pv(a){if(!A.bz(a))return!1
return Math.max(a.gao(),a.gb2())>=20},
pu(a){if(a.ga6())return!1
if(!(a.gO()||a.e==="by_spend"))return!1
if(a.gao()===0)return!1
return!A.bz(a)},
le(a,b){var s,r,q,p,o=B.a.k(a.e)
if(o.length===0)return!1
s=b.Q
r=A.x(s)
q=r.i("C<1,c>")
q=new A.C(s,r.i("c(1)").a(new A.h1()),q).R(0,q.i("l(w.E)").a(new A.h2()))
p=A.o(q,q.$ti.i("d.E"))
if(b.gao()===0)return!1
if(B.b.h(p,o))return!1
if(B.b.v(p,new A.h3(o)))return!1
return!0},
bA(a,b){var s,r,q=B.a.k(a.e)
if(q.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.v(s,new A.iv(q)))return!0
if(B.b.v(s,new A.iw(q)))return!0}r=A.y(a.a)
return r.length!==0&&B.b.v(b.as,new A.ix(r))},
dX(a,b,c,d){return A.pt(a,b,c,d)},
pt(c5,c6,c7,c8){var s=0,r=A.de(t.dl),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4
var $async$dX=A.dg(function(c9,d0){if(c9===1){o.push(d0)
s=p}for(;;)A:switch(s){case 0:c2={}
if(c5.length===0||J.dn(c6)){q=c6
s=1
break}if(!B.b.v(c7,new A.ic())){q=c6
s=1
break}m=t.S
l=t.h
k=A.Y(m,l)
j=A.Y(m,l)
l=t.s
i=A.f([],l)
for(h=c5.length,g=0;g<c5.length;c5.length===h||(0,A.z)(c5),++g){f=c5[g]
if(B.a.k(f.b).length!==0)i.push(f.a)}c8=A.m9(i)
e=A.H(m)
d=A.H(m)
c=A.H(m)
i=t.N
b=A.Y(i,i)
for(h=c5.length,g=0;a=c5.length,g<a;c5.length===h||(0,A.z)(c5),++g){f=c5[g]
a=B.a.k(f.b)
if(a.length!==0)b.aJ(a,new A.id(f))}h=A.H(i)
for(g=0;g<c5.length;c5.length===a||(0,A.z)(c5),++g){a0=B.a.k(c5[g].b)
if(a0.length!==0)h.m(0,a0)}for(a=J.V(c6),a1=0;a1<a.gn(c6);++a1){a2=a.j(c6,a1)
a3=B.a.k(a2.e)
a4=h.h(0,a3)?null:a2.gcz()
a0=a4==null
a5=!a0
if(a5)c.m(0,a1)
a6=a2.a
if(B.a.k(a6).length===0)continue
if(a5)a3=""
if(a3.length!==0){if(h.h(0,a3))continue
a7=A.eT(a6,c5,!1,!1,B.K)
a0=!1
if(a7.length===1)if(!A.m7(a3))if(A.m7(B.b.gaO(a7)))if(!A.ou(a3,B.b.gaO(a7)))a0=A.ot(a3,B.b.gaO(a7))&&B.b.v(c5,new A.ie(a7,a2))
else a0=!0
if(a0){k.q(0,a1,a7)
e.m(0,a1)}continue}a7=A.eT(a6,c5,!0,!0,c8)
if(a7.length===0){a7=A.m6(a6,c5,c8)
if(a7.length!==0)d.m(0,a1)}a8=a7.length===0?a2.gdF():null
a5=a8==null
if(!a5){a6=a8.a
a7=A.eT(a6,c5,!0,!0,c8)
if(a7.length===0){a7=A.m6(a6,c5,c8)
if(a7.length!==0)d.m(0,a1)}a9=A.f([],l)
for(b0=a7.length,g=0;g<a7.length;a7.length===b0||(0,A.z)(a7),++g){f=a7[g]
b1=B.a.B(f,"name:")?B.a.H(f,5):null
if(b1==null)b1=b.j(0,f)
if(A.m8(a6,b1==null?"":b1))a9.push(f)}a7=a9}a0=a0?"":a4
a5=a5?null:a8.b
a0=A.l9([a0,a5==null?"":a5],i)
a5=a0.$ti
a6=new A.aA(a0,a0.r,a5.i("aA<1>"))
a6.c=a0.e
a5=a5.c
while(a6.l()){a0=a6.d
if(a0==null)a0=a5.a(a0)
if(a0.length===0)continue
a9=A.f([],l)
for(b0=a7.length,g=0;g<a7.length;a7.length===b0||(0,A.z)(a7),++g){f=a7[g]
b1=B.a.B(f,"name:")?B.a.H(f,5):null
if(b1==null)b1=b.j(0,f)
if(A.os(a0,b1==null?"":b1))a9.push(f)}a7=a9}if(!d.h(0,a1)&&B.b.ag(a7,new A.ig(a8,a2,b)))continue
a0=A.f([],l)
for(a5=a7.length,g=0;g<a7.length;a7.length===a5||(0,A.z)(a7),++g){f=a7[g]
if((B.a.B(f,"name:")?B.a.H(f,5):null)==null)a0.push(f)}a5=a0.length
if(a5!==0&&a5<=30)k.q(0,a1,a0)
a5=a7.length
if(a5!==a0.length&&a5<=30)j.q(0,a1,a7)}if(k.a===0&&j.a===0){q=c6
s=1
break}b2=new A.ij(b)
l=t.c
h=A.f([],l)
a0=A.H(i)
for(a5=k.$ti,a6=a5.i("as<2>"),a9=new A.as(k,k.r,k.e,a6);a9.l();)for(b0=J.E(a9.d);b0.l();)a0.m(0,A.h(b0.gp()))
a0=A.bb(a0,a0.r,a0.$ti.c)
a9=a0.$ti.c
while(a0.l()){b0=a0.d
h.push(b2.$1(b0==null?a9.a(b0):b0))}c2.a=c7
s=A.cA(c7)?3:4
break
case 3:a0=A.o(h,t.O)
for(a9=new A.b5(k,k.r,k.e,a5.i("b5<1>"));a9.l();)a0.push(a.j(c6,a9.d))
n=a0
if(J.a0(n)>80){q=c6
s=1
break}a0=A.H(i)
for(a9=h.length,g=0;g<h.length;h.length===a9||(0,A.z)(h),++g){a2=h[g]
b0=a2.e
a0.m(0,b0.length!==0?b0:"name:"+a2.a)}l=A.f([],l)
h=A.H(i)
for(a9=j.$ti,b0=new A.as(j,j.r,j.e,a9.i("as<2>"));b0.l();)for(b1=J.E(b0.d);b1.l();)h.m(0,A.h(b1.gp()))
h=A.bb(h,h.r,h.$ti.c)
b0=h.$ti.c
while(h.l()){b1=h.d
if(b1==null)b1=b0.a(b1)
if(!a0.h(0,b1))l.push(b2.$1(b1))}for(h=new A.b5(j,j.r,j.e,a9.i("b5<1>"));h.l();){a0=h.d
if(!k.a0(a0))l.push(a.j(c6,a0))}if(J.a0(n)+l.length>80)j.av(0)
else J.o4(n,l)
if(k.a===0&&j.a===0){q=c6
s=1
break}p=6
c4=c2
s=9
return A.c8(A.cz(c7,n),$async$dX)
case 9:c4.a=d0
p=2
s=8
break
case 6:p=5
c3=o.pop()
q=c6
s=1
break
s=8
break
case 5:s=2
break
case 8:case 4:l=A.f([],t.n)
for(h=J.E(c2.a);h.l();){a=h.gp()
if(a.gao()>0||a.gb2()>0)l.push(a)}h=t.O
a=A.Y(i,h)
a0=A.H(i)
for(a6=new A.as(k,k.r,k.e,a6);a6.l();)for(a9=J.E(a6.d);a9.l();)a0.m(0,A.h(a9.gp()))
for(a6=j.$ti,a9=new A.as(j,j.r,j.e,a6.i("as<2>"));a9.l();)for(b0=J.E(a9.d);b0.l();)a0.m(0,A.h(b0.gp()))
a0=A.bb(a0,a0.r,a0.$ti.c)
a9=a0.$ti.c
while(a0.l()){b0=a0.d
if(b0==null)b0=a9.a(b0)
a.q(0,b0,b2.$1(b0))}b4=new A.ik(A.Y(i,t.C),a,l)
b5=new A.ii(c2,A.h4(c2.a))
b6=A.o(c6,h)
m=A.bx(new A.aN(k,a5.i("aN<1>")),m)
m.C(0,new A.aN(j,a6.i("aN<1>")))
m=A.o(m,A.r(m).c)
B.b.ak(m)
i=m.length
b7=!1
g=0
for(;g<m.length;m.length===i||(0,A.z)(m),++g){a1=m[g]
a7=k.j(0,a1)
b8=a7==null?null:A.m5(a7,b4)
b9=e.h(0,a1)
if(b8==null&&!b9&&j.a0(a1)){h=j.j(0,a1)
h.toString
b8=A.m5(h,b4)}if(b8==null)continue
if(b9){if(!(a1>=0&&a1<b6.length)){q=A.a(b6,a1)
s=1
break A}if(B.b.v(l,new A.ih(b6[a1].cc(""))))continue}c0=B.a.B(b8,"name:")?B.a.H(b8,5):null
h=b6.length
if(c0!=null){if(!(a1>=0&&a1<h)){q=A.a(b6,a1)
s=1
break A}h=b6[a1]
a=c.h(0,a1)?"":null
a0=d.h(0,a1)?"catalog_guess":"catalog_name_fill"
if(!(a1<b6.length)){q=A.a(b6,a1)
s=1
break A}c1=h.dm(a,a0,!0,c0,b6[a1].a)}else{if(!(a1>=0&&a1<h)){q=A.a(b6,a1)
s=1
break A}h=b6[a1]
if(b9)a="catalog_digit_fix"
else a=d.h(0,a1)?"catalog_guess":"catalog_fill"
if(b9||c.h(0,a1)){if(!(a1<b6.length)){q=A.a(b6,a1)
s=1
break A}a0=B.a.k(b6[a1].e)}else a0=null
c1=h.dk(b8,a0,a,!0)}if(!(a1>=0&&a1<b6.length)){q=A.a(b6,a1)
s=1
break A}if(b5.$2(b6[a1],c1))continue
B.b.q(b6,a1,c1)
b7=!0}q=b7?b6:c6
s=1
break
case 1:return A.d9(q,r)
case 2:return A.d8(o.at(-1),r)}})
return A.da($async$dX,r)},
ps(a,b){if(!A.bz(b))return!1
return!A.le(a,b)},
ll(a,b,c){var s,r,q,p,o,n,m,l,k=b.fx
if(k==null||k.a!=="all_company_except"||c==null)return!1
s=A.f([],t.n)
for(r=k.b,r=A.fs(r,A.x(r).c),r=A.bb(r,r.r,A.r(r).c),q=J.ab(c),p=r.$ti.c;r.l();){o=r.d
o=q.X(c,new A.iS(o==null?p.a(o):o))
n=A.o(o,o.$ti.i("d.E"))
if(n.length===0||B.b.gE(n)===b)return!1
B.b.m(s,B.b.gE(n))}if(s.length===0)return!1
r=A.e("[\\p{L}\\p{N}]",!0,!0)
q=A.y(a.a)
m=r.b.test(q)
if(!A.bA(a,b))l=a.d&&m
else l=!0
if(!l)return!1
return!B.b.v(s,new A.iT(a,B.a.k(a.e)))},
li(a,b,c){var s,r,q,p,o,n=b.fy
if(n==null||!a.d)return!1
s=a.a
r=A.cD(s)
if(r.length===0)return!1
q=n.a
p=A.x(q)
o=p.i("C<1,c>")
if(!new A.C(q,p.i("c(1)").a(A.lK()),o).R(0,o.i("l(w.E)").a(new A.i5())).v(0,new A.i6(r)))return!1
return!A.pB(s,A.pn(c==null?A.f([b],t.n):c))},
pn(a){var s,r,q,p,o=A.f([],t.s)
for(s=J.E(a);s.l();){r=s.gp()
B.b.C(o,r.y)
q=r.dy
B.b.C(o,q!=null?q.f:r.as)
p=B.a.k(r.c)
if(p.length!==0)B.b.m(o,p)
p=r.fx
p=p==null?null:p.c
B.b.C(o,p==null?B.f:p)
r=r.fy
r=r==null?null:r.a
B.b.C(o,r==null?B.f:r)}return o},
pB(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.cD(a)
if(g.length===0)return!1
s=A.x(b)
r=s.i("C<1,c>")
r=new A.C(b,s.i("c(1)").a(A.lK()),r).R(0,r.i("l(w.E)").a(new A.iM()))
q=A.o(r,r.$ti.i("d.E"))
p=new A.iO(q)
for(s=" "+g+" ",r=t.N,o=0;o<12;++o){n=B.ak[o]
m=n.b
l=J.a6(m,A.lK(),r)
k=l.R(0,l.$ti.i("l(w.E)").a(new A.iN())).v(0,p)
m=A.o(m,r)
B.b.C(m,n.a)
l=m.length
j=!k
i=0
for(;i<m.length;m.length===l||(0,A.z)(m),++i){h=A.cD(m[i])
if(h.length===0)continue
if(A.P(s," "+h+" ",0)&&j&&!p.$1(h))return!0}}return!1},
lg(a){var s
if(a!=null)s=a.fx!=null||a.gah()||B.b.v(a.y,new A.hZ())
else s=!1
return s},
az(g6,g7,g8,g9,h0,h1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8="tresemme",e9="\u0633\u062a\u064a\u0643",f0="\u0627\u0633\u0628\u0631\u0627\u064a",f1="\u0628\u062e\u0627\u062e",f2="spray",f3="150 \u0645\u0644",f4="toothpaste",f5="nescafe",f6="\u062c\u0648\u0644\u062f",f7="\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648",f8="\u0634\u064a\u0643\u0648\u0644\u0627\u062a\u0629",f9="\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629",g0="\u0627\u063326",g1="\u0627\u0633-26",g2="\u0633\u064a\u0631\u064a\u0644\u0627\u0643",g3="\u062d\u0644\u064a\u0628 \u0627\u0637\u0641\u0627\u0644",g4=g8==null,g5=!g4
if(g5&&g8.fx!=null)return A.ll(g6,g8,h0)
if(g5&&g8.fx==null&&g8.fr===!1&&g8.gah())return A.bA(g6,g8)||A.li(g6,g8,h0)
if(g5&&A.li(g6,g8,h0))return!0
s=$.h6
if(s!=null&&g5&&A.mC(g8)&&s.h(0,A.mA(g6))&&!A.bA(g6,g8))return!1
r=!1
if(h1)if(g5){q=(g8.gO()||g8.e==="by_spend")&&g6.d&&A.ps(g6,g8)
r=q}if(r&&A.lg(g8)&&h0!=null&&J.a0(h0)>1)if(J.dm(h0,new A.ht(g8,g6,g9,h0))&&!A.az(g6,g7,g8,g9,null,!1))r=!1
q=!1
if(!r)if(B.a.k(g7).length===0)if(g5)q=!g8.gah()&&g8.y.length===0
else q=!0
if(q)return!1
if(!g6.d){p=B.a.k(g6.e)
o=!1
if(p.length!==0)if(g5){q=g8.Q
if(q.length!==0)q=B.b.h(q,p)||B.b.v(q,new A.hu(p))
else q=o
o=q}if(g5){q=g8.as
n=q.length!==0&&B.b.v(q,new A.hv(g6))}else n=!1
if(!o&&!n)return!1}q=t.N
m=A.H(q)
if(g9!=null)m.C(0,g9)
if(g5)for(l=g8.y,k=l.length,j=0;j<l.length;l.length===k||(0,A.z)(l),++j)m.m(0,l[j])
i=g5&&h0!=null&&A.pu(g8)&&A.le(g6,g8)&&J.dm(h0,new A.hC(g8,g6,h0))
if(!i&&g5&&g8.as.length!==0){h=A.y(g6.a)
if(h.length!==0&&B.b.v(g8.as,new A.hD(h)))return!0}l=g6.e
p=B.a.k(l)
k=p.length
if(k!==0){if(g5&&g8.Q.length!==0){g=g8.Q
if(B.b.h(g,p))return!0
if(B.b.v(g,new A.hE(p)))return!0}if(k>=6&&B.a.h(g7,p))return!0
if(B.z.h(0,p))k=B.a.h(A.y(g7),"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.y(g7),"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.y(g7),"sunsilk")
else k=!1
if(k)return!0
if(B.y.h(0,p))k=B.a.h(A.y(g7),"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(A.y(g7),e8)
else k=!1
if(k)return!0}if(i)return!1
f=A.y(g6.a)
e=A.y(g7)
d=g5?A.y(g8.b):""
c=e+" "+d
b=A.H(q)
if(g5&&g8.y.length!==0)for(k=g8.y,g=k.length,j=0;j<k.length;k.length===g||(0,A.z)(k),++j){a=A.y(k[j])
if(a.length!==0)b.m(0,a)
b.C(0,A.bj(a,m))}else{b.C(0,A.bj(g7,m))
if(g5&&b.a===0)b.C(0,A.bj(g8.b,m))}a0=A.mx(b)
if(a0.a!==0){a1=a0.v(0,new A.hF(A.bj(f,a0),f))
if(r)a2=(g4?null:g8.e)==="by_spend"
else a2=!1
if(!a1&&!a2)return!1}a3=A.dW(f)
a4=A.pd(g8,g7)
k=a4!=null
if(k&&a3!=null&&a4===a3)return!1
a5=A.lf(g8,g7)
g=a5!=null
if(g&&a3!=null&&a5!==a3)return!1
if(!B.a.h(f,"\u0631\u0648\u0644 \u0627\u0648\u0646"))a6=B.a.h(f,"\u0631\u0648\u0644")&&!B.a.h(f,"\u0628\u062a\u0631\u0648\u0644")||B.a.h(f,"\u0631\u0648\u0648\u0644")||B.a.h(f,e9)||B.a.h(f,"roll on")||B.a.h(f,"rollon")||B.a.h(f,"stick")
else a6=!0
a7=!0
if(!B.a.h(f,f0))if(!B.a.h(f,f1)){if(!B.a.h(f,f2))if(!B.a.h(f,"bodyspray"))a8=B.a.h(f,f3)&&!a6
else a8=a7
else a8=a7
a7=a8}a9=B.a.h(f,"\u0634\u0627\u0645\u0628\u0648")||B.a.h(f,"shampoo")
b0=B.a.h(f,"\u0645\u0639\u062c\u0648\u0646")||B.a.h(f,f4)||B.a.h(f,"\u062a\u0633\u0648\u0633")||B.a.h(f,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(f,"\u0643\u0644\u0648\u0633 \u0627\u0628")||B.a.h(f,"\u0643\u0644\u0648\u0633\u0627\u0628")
a8=!B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647")
b1=!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,f6)||B.a.h(f,f7)||B.a.h(f,"\u0644\u0627\u062a\u064a\u0647")||B.a.h(f,"\u0645\u0648\u0643\u0627")||B.a.h(f,"\u0627\u0633\u0628\u0631\u0633\u0648")||B.a.h(f,"\u0642\u0647\u0648\u0629")||B.a.h(f,"coffee")
b2=B.a.h(f,"\u0643\u064a\u062a")||B.a.h(f,"kitkat")||B.a.h(f,f8)||B.a.h(f,f9)||B.a.h(f,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647")||B.a.h(f,"\u0648\u064a\u0641\u0631")||B.a.h(f,"\u0644\u0648\u062a\u0633")||B.a.h(f,"\u0628\u0631\u0627\u0648\u0646\u064a")||B.a.h(f,"\u0643\u0631\u0627\u0645\u064a\u0644 \u0635\u0646\u062f\u0627\u064a")||B.a.h(f,"\u0634\u0627\u0646\u0643\u064a")||B.a.h(f,"\u0633\u0646\u0627\u0643")
b3=B.a.h(f,g0)||B.a.h(f,"\u0627\u0633 26")||B.a.h(f,g1)||B.a.h(f,"s26")||B.a.h(f,"s-26")||B.a.h(f,g2)||B.a.h(f,"cerelac")||B.a.h(f,"\u0628\u0631\u0648\u062c\u0631\u0633")||B.a.h(f,"\u0628\u0631\u0648\u0645\u064a\u0644")||B.a.h(f,g3)
b4=B.a.h(c,"\u0631\u0648\u0644")||B.a.h(c,"roll")||B.a.h(c,e9)
b5=!0
if(!B.a.h(c,f0))if(!B.a.h(c,f1)){if(!B.a.h(c,f2))b6=B.a.h(c,f3)&&!b4
else b6=b5
b5=b6}if(g5)b7=(g8.gO()||g8.e==="by_spend")&&!g8.ga6()&&A.pv(g8)
else b7=!1
if(!b4)b8=b7&&b5
else b8=!0
if(!b5)b9=b7&&b4
else b9=!0
c0=!0
if(!B.a.h(c,"\u0634\u0627\u0645\u0628\u0648"))if(!B.a.h(c,"shampoo")){b6=A.e("\\b(sh|shmp|shamp)\\b",!0,!1)
b6=b6.b.test(c)
c0=b6}c1=!0
if(!B.a.h(c,"\u0645\u0639\u062c\u0648\u0646"))if(!B.a.h(c,f4)){if(!B.a.h(c,"\u0641\u0645"))if(!B.a.h(c,"oral"))b6=g5&&B.b.v(g8.y,new A.hG())
else b6=c1
else b6=c1
c1=b6}c2=!0
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647"))if(!B.a.h(c,f5)){if(!B.a.h(c,f7))if(!B.a.h(c,"\u0627\u0633\u0628\u0631\u0633\u0648"))if(!B.a.h(c,"\u0642\u0647\u0648\u0629"))b6=B.a.h(c,f6)&&!B.a.h(c,g0)&&!B.a.h(c,g1)&&!B.a.h(c,g2)
else b6=c2
else b6=c2
else b6=c2
c2=b6}c3=B.a.h(c,"\u0643\u064a\u062a")||B.a.h(c,"kitkat")||B.a.h(c,f8)||B.a.h(c,f9)||B.a.h(c,"\u0648\u064a\u0641\u0631")
c4=B.a.h(c,g0)||B.a.h(c,"\u0627\u0633 26")||B.a.h(c,g1)||B.a.h(c,"s26")||B.a.h(c,g2)||B.a.h(c,g3)
if(a9&&c1&&!c0)return!1
b6=!a7
if((!b6||a6)&&c1&&!b9&&!b8)return!1
if(a6&&b6&&b9&&!b8)return!1
if(a7&&!a6&&b8&&!b9)return!1
if(a9)c5=(b9||b8||c1)&&!c0
else c5=!1
if(c5)return!1
if(b0)c5=(c0||b9||b8)&&!c1
else c5=!1
if(c5)return!1
if(b1&&c3&&!c2)return!1
if(b2&&c2&&!c3)return!1
if(b1&&c4&&!c2)return!1
if(b3)c5=(c2||c3)&&!c4
else c5=!1
if(c5)return!1
c6=!0
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")){if(!B.a.h(c,"nescafe gold"))c5=g5&&B.b.v(g8.y,new A.hH())
else c5=c6
c6=c5}if(!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,"\u0646\u0633\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0629"))c7=B.a.h(f,f6)||B.a.h(f,"gold")
else c7=!1
if(c6&&!c7)return!1
if(g5&&g8.as.length!==0){a8=t.U
c8=A.o(new A.u(A.f(f.split(" "),t.s),t.Q.a(new A.hI()),a8),a8.i("d.E"))
a8=A.x(c8)
c5=a8.i("u<1>")
c9=A.o(new A.u(c8,a8.i("l(1)").a(new A.hJ()),c5),c5.i("d.E"))
d0=c8.length>=2&&c9.length>=2
for(a8=g8.as,c5=a8.length,j=0;j<a8.length;a8.length===c5||(0,A.z)(a8),++j){d1=A.y(a8[j])
d2=!0
if(f!==d1)if(!A.P(f,d1,0))d2=A.P(d1,f,0)
if(d2)return!0
if(c8.length>=2){d3=A.pm(d1)
if(d0&&B.b.ag(c9,new A.hw(d3)))return!0
if(d3.a.a>=2&&d3.ag(0,new A.hx(c9)))return!0}}}d4=A.H(q)
if(g5&&g8.y.length!==0)for(g5=g8.y,q=g5.length,j=0;j<g5.length;g5.length===q||(0,A.z)(g5),++j){a=A.y(g5[j])
if(a.length!==0)d4.m(0,a)
d4.C(0,A.bj(a,m))}else if(g5){d4.C(0,A.bj(g8.b,m))
d4.C(0,A.bj(g7,m))}d5=A.mx(d4)
if(r)d6=(g4?null:g8.e)==="by_spend"
else d6=!1
if(d5.a!==0||d6){d7=A.bj(f,d5)
if(d5.a===0||d5.v(0,new A.hy(d7,f))||d6){d8=c1||b9||b8||c0||c2||c3||c4
d9=!0
if(!(c1&&b0))if(!(b9&&a7)){if(!(b8&&a6))if(!(c0&&a9))if(!(c2&&b1))if(!(c3&&b2))g4=c4&&b3
else g4=d9
else g4=d9
else g4=d9
else g4=d9
d9=g4}if(!(d8&&!d9))if(!(k&&a3!=null&&a4===a3))if(!(g&&a3!=null&&a5!==a3))return!0}}if(l.length!==0){if(B.a.h(g7,p))return!0
if(B.z.h(0,p))g4=B.a.h(e,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"sunsilk")
else g4=!1
if(g4)return!0
if(B.y.h(0,p))g4=B.a.h(e,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(e,e8)
else g4=!1
if(g4)return!0}e0=A.dW(f)
g4=A.e("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)\\s*(?:-\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a))?\\s*\\)",!0,!1)
e1=B.a.a3(A.n(g7,g4,""),A.e("[|\u061b,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)|(\\s+\u0648\\s+)",!1,!1))
for(g4=e1.length,g5=t.s,q=t.Q,l=t.U,k=l.i("d.E"),g=!a6,j=0;j<e1.length;e1.length===g4||(0,A.z)(e1),++j){e2=A.y(e1[j])
if(e2.length===0)continue
e3=!0
if(!A.P(e2,"\u0631\u0648\u0644",0))if(!A.P(e2,"roll",0)){a8=A.P(e2,e9,0)
e3=a8}e4=!0
if(!A.P(e2,f0,0))if(!A.P(e2,f1,0)){if(!A.P(e2,f2,0))a8=A.P(e2,f3,0)
else a8=e4
e4=a8}if(a6&&b6&&e4&&!e3)continue
if(a7&&g&&e3&&!e4)continue
e5=A.dW(e2)
a8=e5==null
if(!a8&&e0!=null&&e5!==e0)continue
if(a8&&e0!=null){e6=A.lf(g8,g7)
if(e6!=null&&e6!==e0)continue}if(A.P(f,e2,0))return!0
e7=A.o(new A.u(A.f(e2.split(" "),g5),q.a(new A.hz()),l),k)
if(e7.length!==0){c8=A.o(new A.u(A.f(f.split(" "),g5),q.a(new A.hA()),l),k)
if(B.b.ag(e7,new A.hB(c8,f,m)))return!0}}return!1},
pf(a,b,c){var s,r,q,p,o,n
if(a===b)return!0
s=a.length
if(s===0||b.length===0)return!1
if(B.m.h(0,a)||B.m.h(0,b))return!1
for(r=A.bb(c,c.r,A.r(c).c),q=r.$ti.c;r.l();){p=r.d
o=A.y(p==null?q.a(p):p)
if(o.length!==0)p=a===o||b===o
else p=!1
if(p)return!1}if(0>=s)return A.a(a,0)
r=a[0]
q=b.length
if(0>=q)return A.a(b,0)
if(r!==b[0])return!1
if(s>=4&&q>=4)if(B.a.B(a,b)||B.a.B(b,a))return!0
n=A.ph(a,b)
if(Math.max(s,q)>=5&&n<=1)return!0
return!1},
ph(a,b){var s,r,q,p,o,n,m,l,k,j,i
if(a===b)return 0
s=a.length
if(s===0)return b.length
r=b.length
if(r===0)return s
q=r+1
p=t.S
o=A.aw(q,0,!1,p)
n=A.aw(q,0,!1,p)
for(m=0;m<=r;++m)B.b.q(o,m,m)
for(m=0;m<s;m=l){l=m+1
B.b.q(n,0,l)
for(k=0;k<r;k=i){j=a[m]===b[k]?0:1
i=k+1
B.b.q(n,i,Math.min(n[k]+1,Math.min(o[i]+1,o[k]+j)))}for(k=0;k<=r;++k)B.b.q(o,k,n[k])}return n[r]},
y(a){var s,r=$.hK.j(0,a)
if(r!=null)return r
s=A.pl(a)
if($.hK.a>=2e4)$.hK.av(0)
$.hK.q(0,a,s)
return s},
pm(a){var s,r,q=$.i_.j(0,a)
if(q!=null)return q
s=t.U
r=new A.cL(A.bx(new A.u(new A.u(A.f(a.split(" "),t.s),t.Q.a(new A.i0()),s),s.i("l(d.E)").a(new A.i1()),s.i("u<d.E>")),t.N),t.am)
if($.i_.a>=2e4)$.i_.av(0)
$.i_.q(0,a,r)
return r},
pl(a){var s,r,q=null,p=B.a.k(A.b_(a,!1).toLowerCase()),o=A.e("[\\u064B-\\u0652\\u0640]",!0,!1)
p=A.n(p,o,"")
o=A.e("[\u0623\u0625\u0622]",!0,!1)
p=A.n(p,o,"\u0627")
p=A.n(p,"\u0649","\u064a")
p=A.n(p,"\u0629","\u0647")
p=A.n(p,"\u0624","\u0648")
o=t.gQ
s=t.ey
p=A.aF(A.aF(A.aF(A.aF(A.aF(A.aF(A.aF(A.aF(A.aF(A.n(p,"\u0626","\u064a"),A.e("(\\d+)\\s*(\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644\u0644|\u0645\u0644|\u062c\u0631\u0627\u0645|\u062c\u0645|\u0644\u062a\u0631|\u0643\u062c\u0645|g|ml|kg|l)",!0,!1),s.a(o.a(new A.hL())),q),A.e("\\b(1000|900|750|700|650|600|550|500|450|400|360|350|300|250|220|200|180|150|120|100|90|75|50)(\\d{2,4}\\.\\d{2})\\b",!0,!1),s.a(o.a(new A.hM())),q),A.e("(^|\\s)\u062f\\s+\u0631\\s+[\u0647\u0629]($|\\s)",!0,!1),s.a(o.a(new A.hN())),q),A.e("(^|\\s)\u0643\u0633\\s+(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e|\u0627\u064a\u0633|\u0628\u0644\u0627\u0643|\u062f\u0627\u0631\u0643|\u0627\u0641\u0631\u064a\u0643\u0627\u0646|\u0645\u0627\u0631\u064a\u0646|\u0627\u0628\u0648\u0644\u0648|\u0634\u064a\u0644|\u0634\u0627\u0631\u062c|\u062c\u0648\u0644\u062f|\u0643\u0648\u0644\u062f|\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646)",!0,!1),s.a(o.a(new A.hR())),q),A.e("(^|\\s)(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e)\\s+\u0643\u0633($|\\s)",!0,!1),s.a(o.a(new A.hS())),q),A.e("(^|\\s)(\u0627\u064a\u0633\\s*\u0634\u064a\u0644|\u0627\u064a\u0633\\s*\u062a\u0634\u064a\u0644|ice\\s*chill|\u0628\u0644\u0627\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|black\\s*temptation|\u062f\u0627\u0631\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|dark\\s*temptation|\u0627\u0641\u0631\u064a\u0643\u0627\u0646\\s*\u0643\u0648\u0644)",!0,!1),s.a(o.a(new A.hT())),q),A.e("(^|\\s)\u0632\\s+(\u0645\u0635\u0631\u064a|\u0645\u0635\u0631\u0649|\u0628\u0633\u0645\u062a\u064a|\u0628\u0633\u0645\u062a\u0649|\u0627\u0628\u064a\u0636|\u0623\u0628\u064a\u0636|\u062d\u0628\u0629|\u062d\u0628\u0647|\u0641\u0627\u062e\u0631|\u0627\u0635\u0641\u0631|\u0623\u0635\u0641\u0631|\u0637\u0628\u064a\u0639\u064a|\u0637\u0628\u064a\u0639\u0649|\u0627\u0644\u0636\u062d\u0649|\u0627\u0644\u0636\u062d\u064a|1|2|5)",!0,!1),s.a(o.a(new A.hU())),q),A.e("\\b\u0627\u0631\u0632\\b",!0,!1),s.a(o.a(new A.hV())),q),A.e("(^|\\s)\u0633\u064a\u062f\\s+(\u0645\u0646\u0638\u0641|\u0628\u0627\u0648\u062f\u0631|\u0628\u0648\u062f\u0631|\u0627\u0631\u0636\u064a\u0627\u062a|\u062d\u0645\u0627\u0645|\u0633\u0627\u0626\u0644|\u062a\u0648\u0627\u0644\u064a\u062a)",!0,!1),s.a(o.a(new A.hW())),q)
p=A.n(p,"\u0634\u0627\u0645\u0628\u0648\u0632\u064a\u062a","\u0634\u0627\u0645\u0628\u0648 \u0632\u064a\u062a")
p=A.n(p,"\u0628\u0644\u0633\u0645\u0632\u064a\u062a","\u0628\u0644\u0633\u0645 \u0632\u064a\u062a")
r=A.e("\\b\u062d\u0631\\b",!0,!1)
p=A.n(p,r,"\u062d\u0631\u064a\u0645\u064a")
r=A.e("\\b\u0631\u062c\\b",!0,!1)
p=A.n(p,r,"\u0631\u062c\u0627\u0644\u064a")
r=A.e("\u0631\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0644\\s*\u0623\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0623\u0648\u0646|roll\\s*on|roll-on|rollon|\u0631\u0648\u0648\u0644|\u0631\u0648\u0648\u0648\u0644",!0,!1)
p=A.n(p,r,"\u0631\u0648\u0644")
r=A.e("\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0628\u062e\u0627\u062e|body\\s*spray",!0,!1)
p=A.n(p,r,"\u0627\u0633\u0628\u0631\u0627\u064a")
r=A.e("\u0634\u0627\\s*\u0645\u0628\u0648|\u0634\u0627\\s*\u0645\u0628\u0648\u0627|\u0634\u0645\u0628\u0648|\u0634\u0627\u0645\u0628\u0648\u0627|shampoo",!0,!1)
p=A.n(p,r,"\u0634\u0627\u0645\u0628\u0648")
r=A.e("\u0635\u0627\\s*\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\\s*\u0646\u0633\u0644\u0643|\u0635\u0646\\s*\u0633\u064a\u0644\u0643|\u0635\u0646\\s*\u0633\u0644\u0643|\u0635\u0646\u0633\u0644\u0643|\u0635\u0627\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\u0646\u0633\u0644\u0643|sunsilk",!0,!1)
p=A.n(p,r,"\u0635\u0646\u0633\u064a\u0644\u0643")
r=A.e("\u062a\u0631\u064a\\s*\u0632\u064a\u0645[\u064a\u0647\u0649]|\u062a\u0631\u064a\\s*\u0633\u0645[\u064a\u0647\u0649]|\u062a\u0631\u0632\u064a\u0645[\u064a\u0647\u0649]|tresemme|treseme",!0,!1)
p=A.n(p,r,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")
r=A.e("\u0631\u064a\\s*\u0643\u0633\u0648\u0646\u0627|\u0631\u0643\\s*\u0633\u0648\u0646\u0627|rexona",!0,!1)
p=A.n(p,r,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")
r=A.e("\\baxe\\b",!0,!1)
p=A.n(p,r,"\u0627\u0643\u0633")
r=A.e("\\bclear\\b",!0,!1)
p=A.n(p,r,"\u0643\u0644\u064a\u0631")
r=A.e("\\bdove\\b",!0,!1)
p=A.n(p,r,"\u062f\u0648\u0641")
r=A.e("\u0633\u064a\\s*\u062c\u0646\u0627\u0644|\u0633\u062c\\s*\u0646\u0627\u0644|\\bsignal\\b",!0,!1)
p=A.n(p,r,"\u0633\u064a\u062c\u0646\u0627\u0644")
r=A.e("\u0643\u0644\u0648\u0633\\s*\u0627\u0628|\u0643\u0644\u0648\u0633\u0627\u0628|close\\s*up|closeup|close-up",!0,!1)
p=A.n(p,r,"\u0643\u0644\u0648\u0633 \u0627\u0628")
p=A.n(p,"\u0641\u064a\u0634\u0627\u0631","\u0641\u0634\u0627\u0631")
r=A.e("\u0627\u064a\u0632\u0649\\s*\u0628\u0627\u0633\u062a\u0627|\u0627\u064a\u0632\u064a\\s*\u0628\u0627\u0633\u062a\u0627|easy\\s*pasta",!0,!1)
p=A.n(p,r,"\u0627\u064a\u0632\u064a \u0628\u0627\u0633\u062a\u0627")
r=A.e("\u0645\u064a\u0646\u0649\\s*\u0634\u064a\u0641|\u0645\u064a\u0646\u064a\\s*\u0634\u064a\u0641|mini\\s*chef",!0,!1)
p=A.aF(A.aF(A.aF(A.aF(A.n(p,r,"\u0645\u064a\u0646\u064a \u0634\u064a\u0641"),A.e("(\\d+)\\s*(?:\u0643\u062c\u0645|\u0643\u064a\u0644\u0648|\u0643\u064a\u0644\u0648\u062c\u0631\u0627\u0645|\u0643|kg)(?!\\S)",!1,!1),s.a(o.a(new A.hX())),q),A.e("(\\d+)\\s*(?:\u062c\u0631\u0627\u0645|\u062c\u0645|g)(?!\\S)",!1,!1),s.a(o.a(new A.hY())),q),A.e("(\\d+)\\s*(?:\u0645\u0644\u0649|\u0645\u0644|ml)(?!\\S)",!1,!1),s.a(o.a(new A.hO())),q),A.e("(\\d+)\\s*(?:\u0644\u062a\u0631|liter|l)(?!\\S)",!1,!1),s.a(o.a(new A.hP())),q)
p=A.n(p,"\u0627\u0644\u0635\u062d\u064a","\u0627\u0644\u0636\u062d\u064a")
p=A.n(p,"\u0627\u0644\u0635\u062d\u0649","\u0627\u0644\u0636\u062d\u064a")
if(B.a.h(p,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(p,"\u0627\u0643\u0633"))r=(B.a.h(p,"150 \u0645\u0644")||B.a.h(p,"150ml")||B.a.h(p,"150"))&&!B.a.h(p,"\u0627\u0633\u0628\u0631\u0627\u064a")&&!B.a.h(p,"\u0631\u0648\u0644")&&!B.a.h(p,"\u0633\u062a\u064a\u0643")
else r=!1
if(r)p=A.aF(p,A.e("(\u0631\u064a\u0643\u0633\u0648\u0646\u0627|\u0627\u0643\u0633)",!0,!1),s.a(o.a(new A.hQ())),q)
o=A.e("([\u0648])\\1+",!0,!1)
p=A.n(p,o,"\u0648")
o=A.e("([\u064a])\\1+",!0,!1)
p=A.n(p,o,"\u064a")
o=A.e("([\u0627])\\1+",!0,!1)
p=A.n(p,o,"\u0627")
o=A.e("[^\\w\\s\\u0600-\\u06FF]",!0,!1)
p=A.n(p,o," ")
o=A.e("\\s+",!0,!1)
return B.a.k(A.n(p,o," "))},
pq(a,b){var s,r,q=B.a.k(a),p=A.e("^0\\d{13}$",!0,!1),o=p.b.test(q)?B.a.H(q,1):q
for(p=new A.a8(b,A.r(b).i("a8<1,2>")).gu(0);p.l();){s=p.d
r=s.b
if(B.a.k(r)===q||A.ru(o,r))return B.a.k(s.a)}return null},
pp(a,b){var s,r,q=B.a.k(b)
if(q.length===0)return a
s=A.cD(a)
r=A.cD(q)
if(r.length!==0&&B.a.h(" "+s+" "," "+r+" "))return a
return a+" "+q},
cD(a){var s,r
A.h(a)
s=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.e("[^\\u0600-\\u06FFa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.e("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
pe(a){var s,r,q,p,o,n,m=B.a.a3(a,A.e("[,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)",!1,!1)),l=t.s,k=A.f([],l)
for(s=m.length,r=t.Q,q=t.U,p=q.i("d.E"),o=0;o<m.length;m.length===s||(0,A.z)(m),++o){n=A.o(new A.u(A.f(A.y(m[o]).split(" "),l),r.a(new A.h5()),q),p)
B.b.C(k,n)}l=A.fs(k,t.N)
l=A.o(l,A.r(l).c)
return l},
mD(a){var s
if(a.gW()>0)return a.gW()
s=a.ay
if(s>0)return s
return B.b.V(a.cy,0,new A.iU(),t.i)},
mz(a,b){var s,r,q=t.p
q.a(a)
q.a(b)
s=A.mD(a)
r=A.mD(b)
q=s>0
if(q!==r>0)return q?-1:1
if(s!==r)return B.c.P(r,s)
return B.c.P(b.gU(),a.gU())},
mB(a){var s,r,q,p,o,n,m,l,k=t.N,j=t.S,i=A.Y(k,j)
for(s=J.ab(a),r=s.gu(a);r.l();){q=A.i2(r.gp())
if(q!=null){p=i.j(0,q)
i.q(0,q,(p==null?0:p)+1)}}o=A.Y(k,j)
for(k=s.gu(a);k.l();){j=k.gp()
s=j.e
r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&j.f>0
else s=r
else s=r
if(!s)continue
n=A.mw(j)
q=A.i2(j)
j=q==null
if(!j){s=i.j(0,q)
m=(s==null?0:s)>1}else m=!1
if(m)l=q
else if(A.P(n,"_family",0))l=n
else{j=j?n:q
l=j}j=o.j(0,l)
o.q(0,l,(j==null?0:j)+1)}return new A.al(o,o.$ti.i("al<2>")).v(0,new A.im())},
i2(a){var s,r,q,p,o,n,m=null
if(!a.gO()||a.ga6())return m
s=a.fx
if(s!=null){r=s.b
r=A.fs(r,A.x(r).c)
q=A.o(r,A.r(r).c)
B.b.ak(q)
return"spend_pool_scope:"+s.a+":"+B.b.I(q,",")}r=a.dy
if(r!=null)return r.c>0&&r.e.length!==0?"spend_pool_#"+r.e:m
r=a.Q
if(r.length===0)return m
p=A.x(r)
o=p.i("C<1,c>")
o=new A.C(r,p.i("c(1)").a(new A.i3()),o).R(0,o.i("l(w.E)").a(new A.i4()))
o=A.bx(o,o.$ti.i("d.E"))
n=A.o(o,A.r(o).c)
B.b.ak(n)
if(n.length===0)return m
return"spend_pool_"+B.b.I(n,",")},
mw(a){var s,r,q,p,o="\u0633\u064a\u062c\u0646\u0627\u0644",n="\u0627\u0633\u0628\u0631\u0627\u064a",m=A.y(a.b),l=a.c,k=A.y(l),j=m+" "+k,i=!0
if(!a.ga6()){s=a.y
if(!(B.b.h(s,o)&&B.b.h(s,"\u0643\u0644\u0648\u0633 \u0627\u0628")))i=B.a.h(j,o)&&B.a.h(j,"\u0643\u0644\u0648\u0633")}if(i)return"oral_care_bundle_family"
if(B.a.h(j,"\u0643\u0644\u0648\u0633 \u0627\u0628")||B.a.h(j,"closeup"))return"closeup_family"
i=!0
if(!B.a.h(m,"\u0631\u0648\u0644"))if(!B.a.h(m,"roll"))if(!B.a.h(m,"\u0633\u062a\u064a\u0643"))i=B.a.h(k,"\u0631\u0648\u0644")&&!B.a.h(k,n)
if(i)return"rollon_family"
i=!0
if(!B.a.h(m,n))if(!B.a.h(m,"spray"))if(!B.a.h(m,"\u0628\u062e\u0627\u062e"))if(!B.a.h(m,"\u0634\u0631\u0646\u0643"))i=B.a.h(k,n)&&!B.a.h(k,"\u0631\u0648\u0644")
if(i)return"spray_family"
if(B.a.h(j,"\u0643\u0644\u064a\u0631")||B.a.h(j,"clear"))r="clear_family"
else if(B.a.h(j,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")||B.a.h(j,"tresemme"))r="tresemme_family"
else if(B.a.h(j,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(j,"sunsilk"))r="sunsilk_family"
else if(B.a.h(j,"\u062f\u0648\u0641")||B.a.h(j,"dove"))r="dove_family"
else if(B.a.h(j,o)||B.a.h(j,"signal"))r="signal_family"
else if(B.a.h(j,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(j,"\u0627\u0643\u0633"))r="deodorant_general_family"
else if(B.a.h(j,"\u0643\u064a\u062a")||B.a.h(j,"kitkat"))r="kitkat_family"
else{i=!0
if(!B.a.h(j,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(j,"nescafe gold"))i=B.a.h(j,"\u062c\u0648\u0644\u062f")&&!B.a.h(j,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643")&&!B.a.h(j,"\u0627\u063326")&&!B.a.h(j,"\u0627\u0633-26")
if(i)r="nescafe_gold_family"
else if(B.a.h(j,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647")||B.a.h(j,"nescafe"))r="nescafe_regular_family"
else if(B.a.h(j,"\u0627\u063326")||B.a.h(j,"\u0627\u0633-26")||B.a.h(j,"s26")||B.a.h(j,"s-26")||B.a.h(j,"\u0628\u0631\u0648\u062c\u0631\u0633")||B.a.h(j,"\u0628\u0631\u0648\u0645\u064a\u0644"))r="s26_family"
else if(B.a.h(j,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643")||B.a.h(j,"cerelac"))r="cerelac_family"
else r=B.a.h(j,"\u0646\u0633\u0643\u0648\u064a\u0643")||B.a.h(j,"nesquik")?"nesquik_family":null}if(r!=null){q=A.lf(a,l)
if(q!=null)return r+"_size_"+A.j(q)
return r}l=k.length!==0
p=A.pe(l?k:m)
B.b.ak(p)
if(p.length!==0)return B.b.I(p,"_")
return l?k:m},
nu(a){var s=a.toLowerCase()
return B.a.h(s,"\u0643\u0627\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u0627\u062f\u0628\u0648\u0631\u064a")||B.a.h(s,"cadbury")||B.a.h(s,"\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632")||B.a.h(s,"mondelez")},
t1(a){var s,r,q,p,o,n
for(s=J.E(a),r=0;s.l();){q=s.gp()
p=q.a
o=p.e
n=!0
if(o!=="by_spend")if(o!=="combo_spend")p=o!=="by_quantity"&&p.f>0
else p=n
else p=n
if(p&&q.w>r)r=q.w}return r},
t4(a,b,c,d){if(a<=0)return a
if(c){if(d>1&&a>d)return d
return a}return A.rx(a,b,d)},
rx(a,b,c){if(a<=0)return a
if(!b)return 1
if(c>0&&a>c)return c
return a},
mu(){var s=$.R.j(0,$.lM())
return s instanceof A.cB&&s.b?s:null},
pb(a,b){var s,r
if(A.mu()!=null)return a.$0()
s=new A.cB(A.Y(t.N,t.cl))
r=t.X
return A.t3(new A.fL(a,s,b),A.bi([$.lM(),s],r,r),b.i("aL<0>"))},
iE:function iE(a){this.a=a},
iF:function iF(a){this.a=a},
iG:function iG(a){this.a=a},
iH:function iH(a){this.a=a},
iI:function iI(){},
iJ:function iJ(a){this.a=a},
iK:function iK(){},
iD:function iD(a){this.a=a},
hn:function hn(){},
ho:function ho(){},
hp:function hp(a,b,c){this.a=a
this.b=b
this.c=c},
hq:function hq(){},
hr:function hr(a){this.a=a},
iC:function iC(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
iy:function iy(a){this.a=a},
iB:function iB(a,b){this.a=a
this.b=b},
iz:function iz(a){this.a=a},
iA:function iA(a){this.a=a},
iY:function iY(){},
iW:function iW(a){this.a=a},
iX:function iX(a,b,c){this.a=a
this.b=b
this.c=c},
iV:function iV(a,b){this.a=a
this.b=b},
iu:function iu(a,b){this.a=a
this.b=b},
iQ:function iQ(a,b,c){this.a=a
this.b=b
this.c=c},
iL:function iL(){},
ip:function ip(a){this.a=a},
iq:function iq(a){this.a=a},
ir:function ir(a){this.a=a},
iZ:function iZ(){},
j_:function j_(a){this.a=a},
ia:function ia(){},
ib:function ib(a){this.a=a},
i7:function i7(){},
i8:function i8(){},
i9:function i9(a){this.a=a},
hd:function hd(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
he:function he(){},
hf:function hf(){},
hg:function hg(){},
hh:function hh(){},
hi:function hi(){},
hj:function hj(a){this.a=a},
hk:function hk(a){this.a=a},
hl:function hl(){},
hm:function hm(a){this.a=a},
ha:function ha(){},
hb:function hb(){},
hc:function hc(){},
h7:function h7(){},
h8:function h8(){},
h9:function h9(){},
is:function is(a){this.a=a},
it:function it(a){this.a=a},
h1:function h1(){},
h2:function h2(){},
h3:function h3(a){this.a=a},
iv:function iv(a){this.a=a},
iw:function iw(a){this.a=a},
ix:function ix(a){this.a=a},
ic:function ic(){},
id:function id(a){this.a=a},
ie:function ie(a,b){this.a=a
this.b=b},
ig:function ig(a,b,c){this.a=a
this.b=b
this.c=c},
ij:function ij(a){this.a=a},
ik:function ik(a,b,c){this.a=a
this.b=b
this.c=c},
il:function il(a,b,c){this.a=a
this.b=b
this.c=c},
ii:function ii(a,b){this.a=a
this.b=b},
ih:function ih(a){this.a=a},
iS:function iS(a){this.a=a},
iT:function iT(a,b){this.a=a
this.b=b},
iR:function iR(a){this.a=a},
i5:function i5(){},
i6:function i6(a){this.a=a},
iM:function iM(){},
iO:function iO(a){this.a=a},
iP:function iP(a){this.a=a},
iN:function iN(){},
hZ:function hZ(){},
ht:function ht(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
hu:function hu(a){this.a=a},
hv:function hv(a){this.a=a},
hC:function hC(a,b,c){this.a=a
this.b=b
this.c=c},
hD:function hD(a){this.a=a},
hE:function hE(a){this.a=a},
hF:function hF(a,b){this.a=a
this.b=b},
hG:function hG(){},
hH:function hH(){},
hI:function hI(){},
hJ:function hJ(){},
hw:function hw(a){this.a=a},
hx:function hx(a){this.a=a},
hy:function hy(a,b){this.a=a
this.b=b},
hz:function hz(){},
hA:function hA(){},
hB:function hB(a,b,c){this.a=a
this.b=b
this.c=c},
hs:function hs(a,b){this.a=a
this.b=b},
i0:function i0(){},
i1:function i1(){},
hL:function hL(){},
hM:function hM(){},
hN:function hN(){},
hR:function hR(){},
hS:function hS(){},
hT:function hT(){},
hU:function hU(){},
hV:function hV(){},
hW:function hW(){},
hX:function hX(){},
hY:function hY(){},
hO:function hO(){},
hP:function hP(){},
hQ:function hQ(){},
h5:function h5(){},
iU:function iU(){},
im:function im(){},
i3:function i3(){},
i4:function i4(){},
F:function F(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.r=f
_.w=g},
cB:function cB(a){var _=this
_.a=a
_.b=!0
_.d=_.c=0},
fL:function fL(a,b,c){this.a=a
this.b=b
this.c=c},
fK:function fK(){},
bK:function bK(a,b){this.a=a
this.b=b},
pH(a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4="{MIN_SPEND}",a5=b4===B.c.aB(b4)?""+B.c.D(b4):A.j(b4),a6=A.mE(c0,b6)
if(b1>1){s=""+b1
r=!a7?"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u0645\u062a\u0639\u062f\u062f\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 (Strict Single Long Receipt Stitching & Anti-Merging Policy - AIR-61):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0645\u0639\u064a\u0627\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u062d\u0635\u0631\u0627\u064b]: \u064a\u064f\u0633\u0645\u062d \u0628\u062a\u0639\u062f\u062f \u0627\u0644\u0635\u0648\u0631 \u062d\u0635\u0631\u0627\u064b \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0645\u062b\u0644 \u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629 (Single Continuous Receipt) \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644 \u0646\u0638\u0631\u0627\u064b \u0644\u0637\u0648\u0644\u0647\u0627 (\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u0648\u0644 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u062a\u0631\u0648\u064a\u0633\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u062a\u0627\u0644\u064a \u0644\u0628\u0627\u0642\u064a \u0627\u0644\u0623\u0635\u0646\u0627\u0641\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u062e\u064a\u0631 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0646\u0647\u0627\u0626\u064a \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f).\n  * [\u0645\u0637\u0627\u0628\u0642\u0629 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629]: \u064a\u062c\u0628 \u0623\u0646 \u062a\u062a\u0637\u0627\u0628\u0642 \u0641\u064a \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0646\u0641\u0633 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0646\u0641\u0633 \u0627\u0644\u0641\u0631\u0639\u060c \u0646\u0641\u0633 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0640 POS\u060c \u0646\u0641\u0633 \u0627\u0644\u062a\u0627\u0631\u064a\u062e \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a\u060c \u0646\u0641\u0633 \u0646\u0648\u0639 \u0648\u0631\u0642 \u0627\u0644\u0643\u0627\u0634\u064a\u0631).\n  * [\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication)]: \u0639\u0646\u062f \u0627\u0644\u062a\u0642\u0627\u0637 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629\u060c \u0642\u062f \u064a\u0638\u0647\u0631 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u062e\u064a\u0631 \u0645\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u0623\u0648\u0644\u0649 \u0641\u064a \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u062b\u0627\u0646\u064a\u0629 \u0646\u062a\u064a\u062c\u0629 \u062a\u062f\u0627\u062e\u0644 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u061b \u064a\u062c\u0628 \u062d\u062a\u0645\u0627\u064b \u0639\u062f \u0627\u0644\u0635\u0646\u0641 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 \u0648\u0639\u062f\u0645 \u062a\u0643\u0631\u0627\u0631 \u0643\u0645\u064a\u062a\u0647 \u0623\u0648 \u0642\u064a\u0645\u062a\u0647 \u0645\u0637\u0644\u0642\u0627\u064b.\n  * [\u062d\u0638\u0631 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 (Zero Tolerance for Multi-Receipt Splicing)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0641\u0648\u0627\u062a\u064a\u0631 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0628\u0623\u0631\u0642\u0627\u0645 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0631\u0648\u064a\u0633\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629\u060c \u0641\u0647\u0630\u0647 \u0645\u062e\u0627\u0644\u0641\u0629 \u062c\u0633\u064a\u0645\u0629 \u0648\u062a\u0632\u0648\u064a\u0631\u061b \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b:\n    isValid = false\n    status = "rejected"\n    \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n    \u0648\u0644\u0627 \u062a\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0628\u0631\u0627\u0628\u0637 "+" \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a\u0627\u062a \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 \u0645\u0637\u0644\u0642\u0627\u064b.\n':"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0633\u0645\u0629 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 (Multi-Part & Complementary Receipts Stitching):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0627\u0644\u0646\u0645\u0637 1: \u0623\u062c\u0632\u0627\u0621 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629]: \u062a\u0645 \u0627\u0644\u062a\u0642\u0627\u0637\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644. \u0642\u0645 \u0628\u062f\u0645\u062c \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 \u0639\u0646\u062f \u0641\u0648\u0627\u0635\u0644 \u0627\u0644\u0635\u0648\u0631 (Cross-Seam Deduplication).\n  * [\u0627\u0644\u0646\u0645\u0637 2: \u0628\u0648\u0646\u0627\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629 / \u0628\u0648\u0646 \u0645\u0643\u0645\u0644 \u0644\u0646\u0641\u0633 \u0627\u0644\u0639\u0645\u064a\u0644 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (Complementary Receipts)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0628\u0648\u0646\u0627\u062a \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u064a\u0648\u0645 (\u0623\u062d\u062f\u0647\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0644\u0632\u064a\u0627\u062f\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 \u0648\u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0639\u0631\u0636):\n    - \u0627\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0641\u064a (receiptNumber) \u0628\u0631\u0627\u0628\u0637 " + " (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926").\n    - \u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0648\u0632\u0639\u0629 \u0639\u0628\u0631 \u062c\u0645\u064a\u0639 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 ('+s+' \u0635\u0648\u0631) \u0641\u064a \u0633\u0644\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u062c\u0645\u0639\u0629 \u0645\u062a\u0643\u0627\u0645\u0644\u0629 \u0641\u064a (extractedProducts).\n    - \u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0644\u0643\u0627\u0641\u0629 \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0628\u062f\u0642\u0629\u060c \u0648\u0637\u0628\u0651\u0642 \u0639\u0644\u064a\u0647 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635.\n    - \u0627\u0644\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0627\u0644\u064a\u062f\u0648\u064a\u0629 \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0647\u064a \u0647\u0648\u0627\u0645\u0634 \u062a\u0648\u0636\u064a\u062d\u064a\u0629 \u062a\u0646\u0638\u064a\u0645\u064a\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631 \u0648\u0644\u064a\u0633\u062a \u062a\u0632\u0648\u064a\u0631\u0627\u064b.\n'}else r=""
q=a6.d5(c2)
p=b7.length
s=p!==0
o=s?p:b9
if(o>0)n=s&&p<=25?"\u0642\u0627\u0626\u0645\u0629 \u0643\u0631\u0648\u062a \u0645\u0646\u062a\u062c\u0627\u062a/\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629: "+B.b.I(b7,", ")+".":'\u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 \u0643\u0627\u0641\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0625\u062c\u0645\u0627\u0644\u064a '+o+" \u0635\u0646\u0641 \u0645\u0633\u062c\u0644 \u0628\u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c). \u0627\u0628\u062d\u062b \u0639\u0646 \u0623\u064a \u0645\u0646\u062a\u062c \u062a\u0627\u0628\u0639 \u0644\u0644\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629."
else n=""
m=A.t2(c2,a6.a)
l=A.nu(c2)?'- \ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0648\u0627\u0644\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629 \u0627\u0644\u0639\u0627\u0645\u0629 (AIR-71 - \u062e\u0627\u0635\u0629 \u0628\u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632): \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a" \u0623\u0648 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629" \u062f\u0648\u0646 \u0630\u0643\u0631 \u0635\u0631\u064a\u062d \u0644\u0645\u0627\u0631\u0643\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" \u0648\u0644\u0645 \u064a\u0643\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629\u060c \u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647 \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false. \u0623\u064a \u0633\u0637\u0631 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0647\u0627 (isTargetCompany = true).':'- \ud83d\uded1 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 / \u0627\u0644\u0628\u0627\u0646\u062f\u0644 / \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062c\u0645\u0639\u0629: \u0647\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0639\u0627\u062f\u064a\u0629. \u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c \u0643\u0644 \u0633\u0637\u0631 \u0645\u0646\u062a\u062c \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a extractedProducts \u062f\u0648\u0646 \u062d\u0630\u0641 \u0623\u0648 \u062f\u0645\u062c. \u0623\u064a \u0633\u0637\u0631 \u064a\u0643\u0648\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0623\u0648 \u0627\u0633\u0645\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a "'+c2+'" \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 (isTargetCompany = true) \u0648\u064a\u064f\u062d\u062a\u0633\u0628 \u0633\u0639\u0631\u0647 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 \u0636\u0645\u0646 targetCompanyTotal\u060c \u062d\u062a\u0649 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0633\u0645\u0647 \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a". \u0642\u0627\u0639\u062f\u0629 AIR-71 \u062e\u0627\u0635\u0629 \u0628\u062d\u0645\u0644\u0627\u062a \u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632 \u0641\u0642\u0637 \u0648\u0644\u0627 \u062a\u0646\u0637\u0628\u0642 \u0647\u0646\u0627.'
k=m.length!==0?'\ud83c\udff7\ufe0f \u062d\u0648\u0643\u0645\u0629 \u062a\u0641\u0643\u064a\u0643 \u0648\u062a\u0648\u0631\u064a\u062b \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 (Umbrella Sub-Brands Inheritance - AIR-59):\n- \u0646\u0638\u0631\u0627\u064b \u0644\u0623\u0646 \u0623\u0646\u0638\u0645\u0629 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 (POS) \u0641\u064a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u062a\u0637\u0628\u0639 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0641\u0642\u0637 \u062f\u0648\u0646 \u0627\u0633\u0645 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0642\u0627\u0628\u0636\u0629 "'+c2+'":\n- \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0648\u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0641\u064a \u0647\u0630\u0647 \u0627\u0644\u062d\u0645\u0644\u0629 \u062a\u0634\u0645\u0644 \u0635\u0631\u0627\u062d\u0629\u064b:\n  ['+B.b.I(m,"\u060c ")+"]\n- \u26a0\ufe0f \u0625\u0644\u0632\u0627\u0645 \u0642\u0637\u0639\u064a \u0644\u0646\u0645\u0648\u0630\u062c \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a: \u0623\u064a \u0635\u0646\u0641 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0623\u064a\u0627\u064b \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0627\u0644: \u0635\u0627\u0628\u0648\u0646 \u0623\u0648 \u0633\u0627\u0626\u0644 \u0623\u0648 \u0634\u0627\u0645\u0628\u0648 \u0623\u0648 \u0645\u0633\u062d\u0648\u0642 \u0623\u0648 \u0645\u0646\u0627\u062f\u064a\u0644 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0642\u0627\u0626\u0645\u0629 \u0623\u0639\u0644\u0627\u0647 \u0645\u062b\u0644: "+A.lp(m,0,A.bM(3,"count",t.S),A.x(m).c).I(0,"\u060c ")+') \u0647\u0648 \u0635\u0646\u0641 \u0634\u0631\u0639\u064a \u0648\u0623\u0635\u064a\u0644 \u0648\u0645\u0639\u062a\u0645\u062f \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0628\u0646\u0633\u0628\u0629 100% (\u0639\u064a\u0651\u0646: isTargetCompany = true)\u060c \u0648\u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c\u0647 \u0641\u0648\u0631\u0627\u064b \u0641\u064a (extractedProducts) \u0648\u062c\u0645\u0639 \u0642\u064a\u0645\u062a\u0647 \u0641\u064a (targetCompanyTotal) \u0648\u062a\u0637\u0628\u064a\u0642 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635 \u0639\u0644\u064a\u0647 \u062f\u0648\u0646 \u0623\u064a \u0627\u0633\u062a\u0628\u0639\u0627\u062f.\n':""
if(b6.length!==0){j=new A.cr(b6,A.x(b6).i("cr<1>")).gdw().ac(0,new A.j4(),t.N).I(0,"\n")
i=B.a.h(c2.toLowerCase(),"unilever")||B.a.h(c2,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631")||B.b.v(b6,new A.j5())?'1. [\u062d\u0627\u0631\u0633 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0643\u0644 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a \u0644\u0644\u0639\u0628\u0648\u0629 (Physical Packaging & Form Guard)]:\n   - **\u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 (Roll-on / Stick \u0628\u062d\u062c\u0645 50 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0631\u0648\u0644 \u0623\u0648\u0646 / \u0631\u0648\u0648\u0644 / \u0633\u062a\u064a\u0643 (\u0645\u062b\u0644 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627 \u0631\u0648\u0644 \u0627\u0648\u0646" \u0623\u0648 "\u0627\u0643\u0633 \u0631\u0648\u0644 \u0627\u0648\u0646" 50 \u0645\u0644) \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0644 \u0634\u0631\u0627\u0621 2 \u0631\u0648\u0644 \u0623\u0648\u0646 -> \u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0645\u0637\u0644\u0642\u0627\u064b \u0645\u0637\u0627\u0628\u0642\u062a\u0647 \u0645\u0639 \u0623\u064a \u0642\u0627\u0639\u062f\u0629 \u062a\u062e\u0635 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0645\u062b\u0644 \u0639\u0631\u0648\u0636 \u0627\u0644\u0640 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646) \u062d\u062a\u0649 \u0644\u0648 \u062a\u0636\u0645\u0646\u062a \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0633\u0645 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627" \u0623\u0648 "\u0623\u0643\u0633" \u0623\u0648 "\u062d\u0631\u064a\u0645\u064a" \u0623\u0648 "\u0631\u062c\u0627\u0644\u064a".\n   - **\u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (Aerosol Bodyspray \u0628\u062d\u062c\u0645 150 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0627\u0633\u0628\u0631\u0627\u064a / \u0628\u062e\u0627\u062e \u0645\u0632\u064a\u0644 \u0639\u0631\u0642 \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0639\u0631\u0648\u0636 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0623\u0648 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646/\u0627\u0644\u0634\u0631\u0646\u0643 \u0627\u0644\u0645\u0632\u062f\u0648\u062c)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0645\u0646 \u0645\u0637\u0627\u0628\u0642\u0629 \u0639\u0631\u0648\u0636 \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646.\n   - **\u0627\u0644\u0634\u0627\u0645\u0628\u0648 \u0648\u0627\u0644\u0628\u0644\u0633\u0645 (400 \u0645\u0644 \u0648 360 \u0645\u0644)**: \u0639\u0628\u0648\u0627\u062a \u062a\u0631\u064a\u0632\u064a\u0645\u064a 400 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u062a\u0631\u064a\u0632\u064a\u0645\u064a (2 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 250 \u0645\u0644). \u0639\u0628\u0648\u0627\u062a \u0643\u0644\u064a\u0631 360 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u0643\u0644\u064a\u0631 (1 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 90 \u0645\u0644).\n   - **\u0645\u0639\u062c\u0648\u0646 \u0627\u0644\u0623\u0633\u0646\u0627\u0646 \u0648\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0628\u0639\u062f\u0629**: \u0623\u064a \u0645\u0646\u062a\u062c \u0645\u0639\u062c\u0648\u0646 \u0623\u0633\u0646\u0627\u0646 (\u0645\u062b\u0644 \u0633\u0646\u0633\u0648\u062f\u0627\u064a\u0646 \u0623\u0648 \u0633\u064a\u062c\u0646\u0627\u0644 \u063a\u064a\u0631 \u0645\u0634\u0631\u0648\u0637) \u0623\u0648 \u0645\u0646\u0638\u0641\u0627\u062a (\u0645\u062b\u0644 \u0643\u0644\u0648\u0631\u0643\u0633) \u064a\u064f\u0633\u062a\u0628\u0639\u062f \u0643\u0644\u064a\u0627\u064b \u0648\u0644\u0627 \u064a\u064f\u0645\u0646\u062d \u0623\u064a \u0647\u062f\u0627\u064a\u0627.\n   - **\u062d\u0632\u0645 \u0627\u0644\u0628\u0646\u062f\u0644 \u0627\u0644\u0645\u0632\u062f\u0648\u062c\u0629 \u0648\u0627\u0644\u0634\u0631\u0646\u0643 (Twin Bundles)**: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0635\u0646\u0641 \u062d\u0632\u0645\u0629 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0634\u0631\u0646\u0643 (\u0645\u062b\u0644 \u0639\u0628\u0648\u0629 \u0623\u0643\u0633 2 \u0642\u0637\u0639\u0629 \u0623\u0648 \u0633\u0639\u0631 335 \u062c.\u0645 \u0628\u0635\u0627\u0641\u064a 270 \u062c.\u0645\u060c \u0623\u0648 \u0631\u064a\u0643\u0633\u0648\u0646\u0627 150 \u0645\u0644 275 \u062c.\u0645\u060c \u0623\u0648 \u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 400 \u0645\u0644 \u0643\u0648\u062f 6221155612182\u060c \u0623\u0648 \u0635\u0627\u0646\u0633\u064a\u0644\u0643 \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 350 \u0645\u0644 \u0643\u0648\u062f 6221155611154 \u0628\u0633\u0639\u0631 184 \u062c.\u0645\u060c \u0623\u0648 \u0623\u064a \u0635\u0646\u0641 \u064a\u062a\u0636\u0645\u0646 \u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645 \u0645\u0639\u0627\u064b \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631)\u060c \u064a\u064f\u0639\u0627\u0645\u0644 \u0627\u0644\u0635\u0646\u0641 \u0643\u0640 (2 \u0642\u0637\u0639\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629) \u0648\u064a\u0637\u0627\u0628\u0642 \u0641\u0648\u0631\u0627\u064b \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0640 2 \u0642\u0637\u0639\u0629 \u0648\u062a\u0645\u0646\u062d \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0642\u0631\u0631\u0629 \u0645\u0628\u0627\u0634\u0631\u0629 \u062d\u062a\u0649 \u0644\u0648 \u0637\u064f\u0628\u0639\u062a \u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0641\u064a \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n   - **\u062d\u0638\u0631 \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (Single Large Bottle Invariant - AIR-63)**: \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (\u0628\u062d\u062c\u0645 600 \u0645\u0644\u060c 700 \u0645\u0644\u060c 900 \u0645\u0644\u060c 1 \u0644\u062a\u0631\u060c \u0645\u062b\u0644 "\u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648 600\u0645\u0644" \u0623\u0648 "\u0643\u0644\u064a\u0631 600\u0645\u0644" \u0623\u0648 "\u0635\u0627\u0646\u0633\u064a\u0644\u0643 700\u0645\u0644") \u0647\u064a \u0639\u0628\u0648\u0627\u062a \u0641\u0631\u062f\u064a\u0629 \u0639\u0627\u062f\u064a\u0629 \u062a\u0628\u0627\u0639 \u0628\u0633\u0639\u0631 \u0645\u0631\u062a\u0641\u0639 \u0628\u0637\u0628\u064a\u0639\u062a\u0647\u0627 (200-350 \u062c.\u0645 \u0644\u0644\u0639\u0628\u0648\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0645\u0639\u0627\u0645\u0644\u062a\u0647\u0627 \u0643\u062d\u0632\u0645 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u062a\u0647\u0627 (quantity) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0633\u0639\u0631\u0647\u0627 \u0627\u0644\u0645\u0631\u062a\u0641\u0639 \u0637\u0627\u0644\u0645\u0627 \u0644\u0645 \u064a\u0630\u0643\u0631 \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0635\u0631\u0627\u062d\u0629 \u0623\u0646\u0647 \u0639\u0631\u0636 \u0645\u0632\u062f\u0648\u062c (\u0645\u062b\u0644 "\u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645" \u0623\u0648 "\u0639\u0631\u0636 2\u0642" \u0623\u0648 "\u0628\u0627\u0646\u062f\u0644"). \u0634\u0631\u0627\u0621 1 \u0639\u0628\u0648\u0629 600 \u0645\u0644 = 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637 \u0648\u062a\u0645\u0646\u062d \u0641\u0631\u0635\u0629/\u0647\u062f\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637.\n':'1. [\u062d\u0648\u0643\u0645\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0633\u0644\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062a\u0627\u0645]:\n   - \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" (\u0633\u0648\u0627\u0621 \u0623\u0644\u0628\u0627\u0646\u060c \u0632\u0628\u0627\u062f\u064a\u060c \u062d\u0644\u064a\u0628\u060c \u0623\u062c\u0628\u0627\u0646\u060c \u0639\u0635\u0627\u0626\u0631\u060c \u0628\u0642\u0648\u0644\u064a\u0627\u062a\u060c \u0625\u0644\u062e) \u0648\u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u062a\u064f\u062f\u0631\u062c \u0641\u064a (extractedProducts) \u0648\u062a\u062d\u0633\u0628 \u0641\u064a (targetCompanyTotal).\n   - \u0641\u064a \u0639\u0631\u0648\u0636 \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a (by_spend): \u064a\u064f\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0635\u0627\u0641\u064a \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0644\u0645\u0642\u0627\u0631\u0646\u062a\u0647 \u0628\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628.\n'
h="- \u0645\u062d\u0631\u0643 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0648\u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Promotional Rules Engine):\n"+j+"\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a (Strict Dynamic Rules & Tenant Isolation):\n"+i+'\n2. \u0627\u0641\u062d\u0635 \u0628\u062f\u0642\u0629 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0639 \u0645\u0631\u0627\u0639\u0627\u0629 \u0643\u0627\u0641\u0629 \u0627\u0644\u0627\u062e\u062a\u0644\u0627\u0641\u0627\u062a \u0627\u0644\u0625\u0645\u0644\u0627\u0626\u064a\u0629 \u0648\u0627\u0644\u0637\u0628\u0627\u0639\u064a\u0629 \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n3. [\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062a\u0632\u0627\u0645\u0646\u0629 (Multi-Offer Bundling)]: \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0623\u0635\u0646\u0627\u0641\u0627\u064b \u062a\u062d\u0642\u0642 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a \u0645\u062e\u062a\u0644\u0641 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0642\u0645 \u0628\u062a\u0636\u0645\u064a\u0646 \u0643\u0627\u0641\u0629 \u0645\u0639\u0631\u0641\u0627\u062a \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0641\u064a \u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0644: ["rule_3", "rule_5"])\u060c \u0648\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0643\u0627\u0641\u0622\u062a \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629 \u0641\u064a (matchedRewardAmount)\u060c \u0648\u0643\u062a\u0627\u0628\u0629 \u0645\u0644\u062e\u0635 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0641\u064a (matchedRewardValue).\n4. [\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 \u0623\u0648\u0644\u0627\u064b]: \u0625\u0630\u0627 \u0627\u0646\u0637\u0628\u0642\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0623\u0648 \u0646\u0641\u0633 \u0645\u0628\u0644\u063a \u0627\u0644\u0625\u0646\u0641\u0627\u0642\u060c \u0627\u0628\u062f\u0623 \u0628\u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0630\u0627\u062a \u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 (\u0627\u0644\u0641\u0648\u0627\u062a\u0634\u0631 \u0628\u0642\u064a\u0645\u062a\u0647 \u0627\u0644\u0646\u0642\u062f\u064a\u0629\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0639\u064a\u0646\u064a\u0629 \u0628\u0642\u064a\u0645\u062a\u0647\u0627 \u0641\u064a \u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0628\u062f\u0648\u0646 \u0642\u064a\u0645\u0629 \u062a\u0623\u062a\u064a \u0628\u0639\u062f\u0647\u0627 \u0645\u0631\u062a\u0628\u0629 \u0628\u0627\u0644\u0645\u0633\u062a\u0648\u0649 \u0627\u0644\u0623\u0639\u0644\u0649). \u0627\u0645\u0646\u062d\u0647\u0627 \u062b\u0645 \u0627\u062e\u0635\u0645 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0630\u064a \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647\u060c \u0648\u0644\u0627 \u062a\u064f\u0645\u0646\u062d \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0623\u0642\u0644 \u0625\u0644\u0627 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0645\u062a\u0628\u0642\u064a \u0641\u0642\u0637. \u0644\u0627 \u062a\u062c\u0645\u0639 \u0623\u0628\u062f\u0627\u064b \u0647\u062f\u064a\u0629 \u0623\u0642\u0644 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0628\u0644\u063a (\u0645\u062b\u0627\u0644: 627 \u062c.\u0645 \u0645\u0639 \u0642\u0648\u0627\u0639\u062f 450 \u0648350 \u0648150 = \u0641\u0648\u0627\u062a\u0634\u0631 \u0642\u0627\u0639\u062f\u0629 450 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 + \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0627\u0642\u064a 177\u060c \u0648\u0644\u064a\u0633 4 \xd7 \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150).\n5. [\u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u062a\u062a\u064a\u062d \u0627\u0644\u0645\u0636\u0627\u0639\u0641\u0629\u060c \u0627\u062d\u0633\u0628 \u0639\u062f\u062f \u0645\u0631\u0627\u062a \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0639\u0631\u0636 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0623\u0648 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062a\u0627\u062d\u0629 \u0644\u0647\u0627 \u0641\u0642\u0637 (\u0628\u0639\u062f \u062e\u0635\u0645 \u0645\u0627 \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629) \u0648\u0627\u0636\u0631\u0628 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629 \u0628\u0639\u062f\u062f \u0627\u0644\u0645\u0631\u0627\u062a.\n6. \u0642\u0645 \u0628\u062a\u0639\u0628\u0626\u0629 \u062d\u0642\u0644 (matchedRuleId) \u0628\u0645\u0639\u0631\u0641 \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0623\u0648\u0644\u0649\u060c \u0648(matchedRuleTitle) \u0628\u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0642\u0627\u0639\u062f\u0629\u060c \u0648(matchedRewardType) \u0628\u0646\u0648\u0639 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629.\n7. [\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0633\u062a\u0647\u0644\u0627\u0643 \u0627\u0644\u0643\u0645\u064a\u0627\u062a]: \u0643\u0644 \u0635\u0646\u0641 \u064a\u0637\u0627\u0628\u0642 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0627\u0645\u062a\u0647 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0641\u0642\u0637\u060c \u0648\u062a\u064f\u062e\u0635\u0645 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0633\u062a\u0647\u0644\u0643\u0629 \u0641\u0648\u0631\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0629 \u0644\u0645\u0646\u0639 \u0627\u062d\u062a\u0633\u0627\u0628 \u0646\u0641\u0633 \u0627\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636.\n8. \u0625\u0630\u0627 \u0644\u0645 \u062a\u0646\u0637\u0628\u0642 \u0623\u064a \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f\u060c \u0627\u062a\u0631\u0643 \u062d\u0642\u0644 (matchedRuleId) \u0641\u0627\u0631\u063a\u0627\u064b "" \u0648\u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 \u0641\u0627\u0631\u063a\u0629 [].\n'}else h=""
if(b8.length!==0){s=A.x(b8)
g="- \u062f\u0644\u064a\u0644 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0627\u0644\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0647\u064a\u0643\u0644\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 (Store Branches & POS Signatures):\n"+new A.C(b8,s.i("c(1)").a(new A.j6()),s.i("C<1,c>")).I(0,"\n")+'\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0648\u0642\u0648\u0627\u0639\u062f \u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f (Mandatory Branch Matching Rules):\n1. [\u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0644\u0642\u0629 \u0631\u0642\u0645 1]: \u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0648\u0631\u0642\u0645 \u0627\u0644\u0640 POS \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "Store: 224" \u0623\u0648 "Store: 243" \u0623\u0648 "POS: 224" \u0623\u0648 \u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 \u0636\u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u0639\u0627\u0645\u0644\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0645\u062b\u0644 "93/3/224/...") \u0645\u0639 \u062f\u0644\u064a\u0644 \u0623\u0643\u0648\u0627\u062f \u0648\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n2. [\u062a\u062c\u0627\u0647\u0644 \u0646\u0635\u0648\u0635 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0648\u0627\u0644\u0627\u0641\u062a\u062a\u0627\u062d\u0627\u062a \u0641\u064a \u0627\u0644\u062a\u0630\u064a\u064a\u0644]: \u0644\u0627 \u062a\u0633\u062a\u062e\u062f\u0645 \u0623\u0628\u062f\u0627\u064b \u0627\u0644\u0639\u0628\u0627\u0631\u0627\u062a \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 \u0623\u0633\u0641\u0644\u0647\u0627 (\u0645\u062b\u0644: "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 \u0645\u062f\u064a\u0646\u0629 \u0628\u062f\u0631" \u0623\u0648 "\u0632\u0648\u0631\u0648\u0627 \u0641\u0631\u0639\u0646\u0627 \u0627\u0644\u062c\u062f\u064a\u062f") \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0641\u0631\u0639\u061b \u0641\u0647\u0630\u0647 \u0625\u0639\u0644\u0627\u0646\u0627\u062a \u062a\u0633\u0648\u064a\u0642\u064a\u0629 \u0639\u0627\u0645\u0629 \u0644\u062c\u0645\u064a\u0639 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0644\u064a\u0633\u062a \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0630\u064a \u0623\u0635\u062f\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629. \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0627\u0644\u0645\u0635\u062f\u0631 \u0647\u0648 \u0627\u0644\u0645\u0643\u062a\u0648\u0628 \u0641\u064a \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 (Store Code / POS).\n3. [\u0627\u0644\u0646\u062a\u064a\u062c\u0629]: \u0625\u0630\u0627 \u062a\u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639 \u0623\u064a \u0641\u0631\u0639 \u0645\u0646 \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0641\u064a \u0627\u0644\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0627\u0644: Store 224 \u064a\u0637\u0627\u0628\u0642 \u0641\u0631\u0639 \u0639\u062c\u0645\u064a \u0633\u062a\u0627\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f)\u060c \u0641\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 (isBranchMatched = true) \u0648\u062a\u0639\u064a\u064a\u0646 (branchDetected = \u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0644\u0643\u0648\u062f).\n'}else g=""
if(B.a.k(c1).length!==0){s=B.a.a3(c1,A.e("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
f=A.x(s)
e=f.i("C<1,c>")
e=new A.C(s,f.i("c(1)").a(new A.j7()),e).R(0,e.i("l(w.E)").a(new A.j8()))
d=A.o(e,e.$ti.i("d.E"))
c=d.length>1?"\u062a\u0634\u0645\u0644 \u0623\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0622\u062a\u064a\u0629: ["+B.b.I(d," \u0623\u0648 ")+"] (\u0623\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u064a \u0633\u0644\u0633\u0644\u0629 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0645\u0639\u062a\u0645\u062f\u0629 \u0648\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647\u0627 \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629)":'"'+c1+'"'
s=!b2&&a9.length!==0
f="- \u0627\u0644\u0633\u0644\u0633\u0644\u0629/\u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0644\u062d\u0645\u0644\u0629: "+c
b=s?f+".\n- \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u062d\u0635\u0631\u0627\u064b \u0644\u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636: ["+B.b.I(a9,"\u060c ")+"].\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u0633\u0644\u0633\u0644\u0629: \u0627\u0641\u062d\u0635 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 (Store ID / POS) \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646\u0647 \u0623\u0648 \u0631\u0642\u0645\u0647 \u0641\u064a (branchDetected). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u062d\u062f \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 \u0623\u0648 \u062a\u062d\u0645\u0644 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0644\u0641\u0631\u0639 \u0645\u0639\u062a\u0645\u062f\u060c \u062d\u062f\u062f (isBranchMatched = true). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 ("+B.b.I(d," \u0623\u0648 ")+"), \u0641\u0644\u0627 \u062a\u0639\u062a\u0628\u0631\u0647\u0627 \u0623\u0628\u062f\u0627\u064b \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0644 \u062d\u062f\u062f (isBranchMatched = true) \u0637\u0627\u0644\u0645\u0627 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639\u062a\u0645\u062f.\n"+g+"\n":f+" (\u0643\u0627\u0641\u0629 \u0627\u0644\u0641\u0631\u0648\u0639 \u0645\u0634\u0645\u0648\u0644\u0629).\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639: \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected)\u060c \u0648\u062d\u062f\u062f (isBranchMatched = true) \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.\n"+g+"\n"}else b=g.length!==0?g:""
b+='\n- \u0645\u0635\u062f\u0631 \u0627\u0644\u0641\u0631\u0639 (branchDetected): \u062e\u0630 \u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 (\u0636\u0645\u0646 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Store/POS) \u0623\u0648 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u0642\u0637\u060c \u0648\u0644\u0627 \u062a\u0623\u062e\u0630\u0647 \u0623\u0628\u062f\u0627\u064b \u0645\u0646 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0623\u0648 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 ...").\n'
if(a8){a=b3>0?" \u0628\u062d\u062f \u0623\u0642\u0635\u0649 "+b3+" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629":""
if(b5==="quantity")a0="- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0637\u0631\u062f\u064a\u0627\u064b \u0645\u0639 \u062a\u0643\u0631\u0627\u0631 \u0648\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0646\u062a\u062c \u0627\u0644\u0645\u0634\u0631\u0648\u0637 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0627\u0644: \u0634\u0631\u0627\u0621 1 \u0642\u0637\u0639\u0629 = 1 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u0629\u060c \u0634\u0631\u0627\u0621 2 \u0642\u0637\u0639\u0629 = 2 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u062a\u0627\u0646\u060c \u0634\u0631\u0627\u0621 3 \u0642\u0637\u0639 = 3 \u0647\u062f\u0627\u064a\u0627/\u0641\u0631\u0635)"+a+".\n"
else a0=b5==="spend"?"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0648\u0627\u0644\u0644\u0639\u0628 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0628\u0644\u063a: \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0647\u0648 "+a5+" \u062c.\u0645. \u0643\u0644 \u0645\u0636\u0627\u0639\u0641 \u0644\u0647\u0630\u0627 \u0627\u0644\u0645\u0628\u0644\u063a \u0645\u0646 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u064a\u0645\u0646\u062d \u0627\u0644\u0639\u0645\u064a\u0644 \u0641\u0631\u0635\u0629 \u0625\u0636\u0627\u0641\u064a\u0629"+a+".\n":"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0641\u0648\u0631\u064a\u0629 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062a\u0636\u0627\u0639\u0641 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0642\u064a\u0645\u0629 \u0627\u0644\u0634\u0631\u0627\u0621 ("+a5+" \u062c.\u0645)"+a+".\n"}else a0=""
a1=a7?'- [\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628]: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0639\u0644\u0649 \u0628\u0648\u0646\u064a\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u064a\u0646 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0648\u0627\u0644\u064a\u0648\u0645 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (\u0623\u062d\u062f\u0647\u0645\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 \u0645\u062f\u0648\u0646 \u0639\u0644\u064a\u0647 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629"): \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645\u064a \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0645\u062f\u0645\u062c\u064a\u0646 \u0628\u0641\u0627\u0635\u0644 " + " \u0641\u064a (receiptNumber) (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926")\u060c \u0648\u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0645\u0646 \u0643\u0644\u0627 \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0641\u064a (extractedProducts)\u060c \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0645\u062c\u0645\u0648\u0639 \u0642\u064a\u0645\u062a\u0647\u0645\u0627 \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0641\u064a (targetCompanyTotal) (\u0645\u062b\u0627\u0644: 751.00 + 55.00 = 806.00 \u062c.\u0645)\u060c \u0648\u0637\u0628\u0651\u0642 \u0627\u0644\u0639\u0631\u0636 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0639\u0644\u0649 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a.':'- [\u0645\u0639\u064a\u0627\u0631 \u0646\u0632\u0627\u0647\u0629 \u0648\u0627\u0633\u062a\u0642\u0644\u0627\u0644\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 - AIR-61]:\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u062f\u0645\u062c \u0623\u0648 \u062c\u0645\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0646\u0641\u0635\u0644 (\u0633\u0648\u0627\u0621 \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0645\u0627 \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u0623\u0648 \u062a\u0645 \u0631\u0641\u0639\u0647\u0645\u0627 \u0643\u0623\u062c\u0632\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629) \u0644\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0642\u064a\u0645\u0629 \u0623\u0648 \u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0625\u0646\u0641\u0627\u0642.\n  * \u0643\u0644 \u0645\u0637\u0627\u0644\u0628\u0629 \u0623\u0648 \u0645\u0639\u0627\u0645\u0644\u0629 \u064a\u062c\u0628 \u0623\u0646 \u062a\u0633\u062a\u0646\u062f \u0625\u0644\u0649 [\u0641\u0627\u062a\u0648\u0631\u0629 \u0643\u0627\u0634\u064a\u0631 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0628\u0630\u0627\u062a\u0647\u0627] \u0628\u0631\u0623\u0633 \u0648\u0627\u062d\u062f\u0629 \u0648\u0631\u0642\u0645 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f \u0648\u062a\u0627\u0631\u064a\u062e \u0648\u062a\u0648\u0642\u064a\u062a \u0648\u0627\u062d\u062f \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0648\u0627\u062d\u062f.\n  * \u0625\u0630\u0627 \u0638\u0647\u0631 \u0641\u064a \u0627\u0644\u0635\u0648\u0631\u0629 \u0623\u0648 \u0627\u0644\u0645\u0631\u0641\u0642\u0627\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0628\u0623\u0631\u0642\u0627\u0645 \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629: \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b isValid = false\u060c \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0642\u064a\u0645\u0647\u0645\u0627\u060c \u0648\u0644\u0627 \u062a\u0636\u0639 \u0641\u0627\u0635\u0644 "+" \u0641\u064a \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n  * \u0627\u0644\u0627\u0633\u062a\u062b\u0646\u0627\u0621 \u0627\u0644\u0648\u062d\u064a\u062f \u0644\u0644\u0635\u0648\u0631 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0647\u0648: \u0627\u0644\u062a\u0642\u0627\u0637 [\u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629] \u0627\u0644\u062a\u064a \u0644\u0627 \u064a\u062a\u0633\u0639 \u0644\u0647\u0627 \u0643\u0627\u062f\u0631 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u060c \u0645\u0639 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u062a\u0627\u0645 \u0644\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication).'
if(B.a.k(b0).length!==0){s=A.n(b0,"{TARGET_COMPANY}",c2)
f=B.b.I(a6.dL(c0),", ")
s=A.n(s,"{REQUIRED_PRODUCTS}",f)
s=A.n(s,"{RETAIL_CHAIN}",c1)
f=B.b.I(a9,", ")
a2=A.n(s,"{BRANCHES}",f)
if(b4>0)a2=A.n(a2,a4,a5)
else{s=A.e("\\n?-?\\s*\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u064a\u062c\u0628 \u0623\u0646 \u064a\u0644\u0628\u064a \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649\\s*\\{MIN_SPEND\\}[^\\n]*",!0,!1)
s=A.n(a2,s,"")
a2=A.n(s,a4,"0")}a3=a2+("\n\u062a\u0646\u0628\u064a\u0647\u0627\u062a \u0625\u0636\u0627\u0641\u064a\u0629 \u0647\u0627\u0645\u0629 \u062c\u062f\u0627\u064b:\n1. \u0627\u0628\u062d\u062b \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 (Date / \u0627\u0644\u062a\u0627\u0631\u064a\u062e) \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647 \u0628\u0648\u0636\u0648\u062d \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n2. \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Transaction ID \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0639\u0645\u0644\u064a\u0629 \u0641\u064a \u062d\u0642\u0644 receiptNumber (\u0645\u062b\u0627\u0644: TP0001000420897 \u0623\u0648 07611-019260005484 \u0623\u0648 120001000420897). \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647. \u0625\u064a\u0627\u0643 \u0648\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 \u0627\u0644\u0628\u0637\u0627\u0642\u0629 \u0627\u0644\u0636\u0631\u064a\u0628\u064a\u0629 (\u0628.\u0636 / Tax ID) \u0623\u0648 \u0627\u0644\u0633\u062c\u0644 \u0627\u0644\u062a\u062c\u0627\u0631\u064a (\u0633.\u062a / CR) \u0643\u0631\u0642\u0645 \u0644\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n3. \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u062f\u0642\u0629.\n"+b+"\n"+n+"\n"+q+"\n"+h+"\n"+a0+r+"\n\n"+k+'\n\ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n- \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n- \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n- \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n  * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n'+l+'\n- \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n\ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n- \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n- \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n\n\ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n- [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n- [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n'+a1+'\n- [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n- [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n- [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n- \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n- [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n  * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n  * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n  * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n- \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628 \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645\u060c \u0648\u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645\u060c \u0648\u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645\u060c \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n- \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n\n\u062a\u0623\u0643\u062f \u0645\u0646 \u0625\u0631\u062c\u0627\u0639 \u0627\u0644\u0646\u062a\u064a\u062c\u0629 \u0628\u0635\u064a\u063a\u0629 JSON \u0627\u0644\u0645\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0627\u0644\u062d\u0642\u0648\u0644 \u0627\u0644\u0645\u0641\u0631\u0648\u0636\u0629:\nisValid (boolean), receiptNumber (string), targetCompanyTotal (number), receiptDate (string), receiptTime (string), storeChainDetected (string), branchDetected (string), isBranchMatched (boolean), isHandwritten (boolean), isThermalPosReceipt (boolean), isTampered (boolean), isScreenCapture (boolean), chancesEarned (integer), message (string).\n')}else a3='        \u0623\u0646\u062a \u0645\u0633\u0627\u0639\u062f \u0630\u0643\u064a \u0648\u0645\u062f\u0642\u0642 \u0645\u0627\u0644\u064a \u0648\u0623\u0645\u0646\u064a \u0641\u0627\u0626\u0642 \u0627\u0644\u062f\u0642\u0629 \u0645\u062a\u062e\u0635\u0635 \u0641\u064a \u0641\u062d\u0635 \u0648\u062a\u062f\u0642\u064a\u0642 \u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a \u0648\u0643\u0634\u0641 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0644\u0639\u0631\u0648\u0636 "'+c2+'".\n        \u0642\u0645 \u0628\u062a\u062d\u0644\u064a\u0644 \u0635\u0648\u0631\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0645\u0631\u0641\u0642\u0629 \u0641\u0648\u0631\u064a\u0627\u064b \u0648\u0628\u0623\u0642\u0635\u0649 \u0633\u0631\u0639\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u062a\u0627\u0644\u064a\u0629:\n        \n        1. "\u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639": \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0633\u0644\u0633\u0644\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0641\u064a (storeChainDetected)\u060c \u0648\u0627\u0633\u0645 \u0623\u0648 \u0631\u0642\u0645 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected).\n        '+b+'\n        2. "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" (Receipt Number \u0623\u0648 Transaction ID). \u0642\u062f \u064a\u0643\u0648\u0646 \u0631\u0642\u0645 \u0627\u0644\u0628\u0648\u0646 \u0623\u0648 \u0627\u0644\u062a\u0631\u0643\u064a\u0628\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u0627\u0644\u0623\u0639\u0644\u0649 \u0623\u0648 \u0627\u0644\u0623\u0633\u0641\u0644 (\u0645\u062b\u0627\u0644: 295/8/211/220726)\u060c \u0627\u0628\u062d\u062b \u0639\u0646\u0647 \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647. \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647.\n        3. "\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621" (Receipt Date). \u0627\u0633\u062a\u062e\u0631\u062c \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u064a\u0648\u0645 \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n        4. '+n+"\n        5. "+q+"\n        6. "+h+"\n        7. \u0627\u062d\u0633\u0628 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0624\u0647\u0644 \u0644\u0644\u062d\u0645\u0644\u0629 \u0641\u064a \u062d\u0642\u0644 (targetCompanyTotal).\n        8. "+a0+r+"\n        \n        "+k+'\n        \ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n        - \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n        - \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n        - \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n          * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n          * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n        - \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n        \ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n        - \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n        - \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n        \n        \ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n        - [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n        - [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n        '+a1+'\n        - [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n        - [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n        - [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n        \n        \u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n        - [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n          * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n          * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n          * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n        - \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628:\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 198).\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645 \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 230).\n          * \u0648\u0636\u0639 \u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 32).\n          * \u0648\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u062f\u0641\u0648\u0639 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n        - \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n        \n        \u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u0648\u0627\u0641\u0642\u0629 (isValid = true):\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0623\u0635\u0644\u064a \u0648\u062d\u0642\u064a\u0642\u064a \u0648\u0645\u0642\u0631\u0648\u0621 \u0648\u063a\u064a\u0631 \u0645\u0643\u062a\u0648\u0628 \u0628\u0627\u0644\u064a\u062f (isThermalPosReceipt = true \u0648 isHandwritten = false).\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0648\u0627\u0636\u062d\u0627\u064b \u0648\u0645\u0648\u062c\u0648\u062f\u0627\u064b.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0633\u0627\u0631\u064a\u0629 \u0648\u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u062a\u0627\u0631\u064a\u062e \u0634\u0631\u0627\u0621 \u0648\u0627\u0636\u062d.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0634\u062a\u0645\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0645\u0624\u0647\u0644\u0629 \u0644\u0644\u0639\u0631\u0636 \u0645\u0646 "'+c2+'" \u0648\u0641\u0642 \u0627\u0644\u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u062d\u062f\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u064a\u0646 \u0644\u0644\u0639\u0631\u0636 (isBranchMatched = true).\n        \n        \u0641\u064a \u062d\u0642\u0644 \u0627\u0644\u0640 (message)\u060c \u0642\u0645 \u0628\u0643\u062a\u0627\u0628\u0629 \u062a\u0642\u0631\u064a\u0631 \u0628\u0627\u0644\u0644\u063a\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0645\u0648\u062c\u0632 \u0648\u062f\u0642\u064a\u0642 \u0628\u0646\u062a\u064a\u062c\u0629 \u0627\u0644\u0641\u062d\u0635.\n      '
a3=B.a.h(a3,"TAG-84")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 (POS Name/Numbers Line Pairing - TAG-84):\n- \u0628\u0639\u0636 \u0627\u0644\u0628\u0648\u0646\u0627\u062a (\u0645\u062b\u0644 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a\u060c \u0648\u0645\u0646\u0647\u0627 \u0641\u0631\u0639 418) \u0628\u062a\u0637\u0628\u0639 \u0643\u0644 \u0635\u0646\u0641 \u0641\u064a \u0633\u0637\u0631\u064a\u0646: \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0648\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647.\n- \u062d\u062f\u062f \u0623\u0648\u0644\u0627\u064b \u0627\u062a\u062c\u0627\u0647 \u0627\u0644\u0631\u0628\u0637 \u0641\u064a \u0627\u0644\u0628\u0648\u0646 \u0646\u0641\u0633\u0647 \u0642\u0628\u0644 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u064a \u0635\u0646\u0641:\n  * \u0644\u0648 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0641\u064a \u0642\u0627\u0626\u0645\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0633\u0628\u0648\u0642 \u0628\u0627\u0633\u0645 \u0635\u0646\u0641 \u0641\u0648\u0642\u0647\u060c \u0623\u0648 \u0622\u062e\u0631 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0642\u0628\u0644 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a ("\u0639\u062f\u062f \u0627\u0644\u0642\u0637\u0639" / "\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a") \u0645\u0634 \u0645\u062a\u0628\u0648\u0639 \u0628\u0627\u0633\u0645 \u062a\u062d\u062a\u0647\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 **\u0641\u0648\u0642** \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647: \u0627\u0631\u0628\u0637 \u0643\u0644 \u0627\u0633\u0645 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a **\u062a\u062d\u062a\u0647 \u0645\u0628\u0627\u0634\u0631\u0629**\u060c \u0648\u0625\u064a\u0627\u0643 \u062a\u0631\u0628\u0637\u0647 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a \u0641\u0648\u0642\u0647.\n  * \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a\u060c \u062e\u062f \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0645\u0646 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631.\n- \u0627\u062e\u062a\u0628\u0627\u0631 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u0625\u0644\u0632\u0627\u0645\u064a \u0628\u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0648\u0632\u0648\u0646\u0629: \u0633\u0637\u0631 \u0643\u0645\u064a\u062a\u0647 \u0643\u0633\u0631 \u0639\u0634\u0631\u064a (\u0645\u062b\u0644 0.250 \u0623\u0648 0.492) \u0644\u0627\u0632\u0645 \u064a\u062a\u062d\u0642\u0642 \u0641\u064a\u0647 \u0627\u0644\u0633\u0639\u0631 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 = \u0627\u0644\u0642\u064a\u0645\u0629 (\u0645\u062b\u0644\u0627\u064b 390.00 \xd7 0.250 = 97.50)\u060c \u0648\u0644\u0627\u0632\u0645 \u0627\u0633\u0645\u0647 \u064a\u0643\u0648\u0646 \u0635\u0646\u0641 \u0628\u064a\u062a\u0628\u0627\u0639 \u0628\u0627\u0644\u0648\u0632\u0646 (\u062c\u0628\u0646\u060c \u0645\u062e\u0644\u0644\u060c \u0644\u062d\u0648\u0645\u060c \u0641\u0627\u0643\u0647\u0629...). \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0627\u0644\u0644\u064a \u0631\u0628\u0637\u062a\u0647 \u0628\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u0648\u0632\u0648\u0646 \u0635\u0646\u0641 \u0645\u0639\u0628\u0623 \u0628\u0627\u0644\u0642\u0637\u0639\u0629\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0631\u0628\u0637 \u0645\u0632\u0627\u062d \u0628\u0633\u0637\u0631: \u0635\u062d\u062d \u0627\u0644\u0627\u062a\u062c\u0627\u0647 \u0644\u0643\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641.\n- \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0633\u0639\u0631 \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0644\u0644\u0635\u0646\u0641 \u0647\u0645\u0627 \u0627\u0644\u0644\u064a \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0645\u0631\u062a\u0628\u0637 \u0628\u064a\u0647 \u0628\u0627\u0644\u0638\u0628\u0637. \u0644\u0627 \u062a\u0627\u062e\u062f \u0628\u0627\u0631\u0643\u0648\u062f \u0623\u0648 \u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0635\u0646\u0641 \u0645\u062c\u0627\u0648\u0631.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a 36/13/418/271126\u060c \u0627\u0644\u0627\u0633\u0645 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645):\n  "\u0627\u064a\u0632\u064a\u0633 \u0644\u064a\u0645\u0648\u0646 12 \u0641\u062a\u0644\u0629" \u2190 18.00 / 18.00 / 1 / 6223000470015\n  "\u0643\u0646\u0648\u0631 \u062a\u062a\u0628\u064a\u0644\u0629 \u0627\u0644\u0628\u0637\u0627\u0637\u0633 6 \u062c\u0645 \u0639\u0644\u0628\u0647 \xd7 40 \u0642\u0637\u0639\u0647" \u2190 130.00 / 130.00 / 1 / 6221155141507\n  "\u0631\u0648\u0632 \u062c\u0627\u0631\u062f\u0646 \u0632\u064a\u062a \u0630\u0631\u0629 1.5 \u0644\u062a\u0631" \u2190 195.00 / 195.00 / 1 / 6223006115798\n  "\u0634\u064a\u062f\u0631 \u0637\u0628\u064a\u0639\u064a \u0627\u0635\u0641\u0631 \u0627\u064a\u0631\u0644\u0627\u0646\u062f\u064a" \u2190 97.50 / 390.00 / 0.250 / 2303005000005 (\u0645\u0648\u0632\u0648\u0646: 390 \xd7 0.250 = 97.50 \u2714)\n  \u064a\u0639\u0646\u064a \u0635\u0646\u0641 \u0643\u0646\u0648\u0631 \u0647\u0646\u0627 \u0633\u0639\u0631\u0647 130 \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0647 6221155141507\u060c \u0645\u0634 18.\n'
return B.a.h(a3,"TAG-87")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u062e\u0635\u0645 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0642\u0637 (Printed Discount Only - TAG-87):\n- \u0627\u0644\u062e\u0635\u0645 \u0628\u064a\u062a\u062d\u0633\u0628 \u0628\u0633 \u0644\u0648 \u0641\u064a \u0633\u0637\u0631 "\u062e\u0635\u0645" \u0645\u0637\u0628\u0648\u0639 **\u062a\u062d\u062a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0645\u0628\u0627\u0634\u0631\u0629** (\u0645\u0628\u0644\u063a \u0628\u0639\u0644\u0627\u0645\u0629 \u0646\u0627\u0642\u0635 \u0632\u064a 12.00-)\u060c \u0648\u0642\u0628\u0644 \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647.\n- \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0627\u0644\u0635\u0646\u0641: discountAmount = 0 \u0648 discountPercent = 0 \u0648 originalPrice = price = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0644\u0644\u0642\u0637\u0639\u0629 (\u0627\u0644\u0642\u064a\u0645\u0629 \xf7 \u0627\u0644\u0643\u0645\u064a\u0629). \u0645\u0645\u0646\u0648\u0639 \u062a\u062e\u062a\u0631\u0639 \u062e\u0635\u0645.\n- \u0645\u0645\u0646\u0648\u0639 \u062a\u0627\u062e\u062f \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0635\u0646\u0641 \u062a\u0627\u0646\u064a\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u062a\u062d\u0633\u0628 \u062e\u0635\u0645 \u0645\u0646 \u0643\u0644\u0645\u0629 \u0627\u0644\u0639\u0631\u0636 \u0623\u0648 \u0627\u0644\u0646\u0633\u0628\u0629 \u0627\u0644\u0645\u0643\u062a\u0648\u0628\u0629 \u0641\u064a \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 (\u0632\u064a "\u062e\u0635\u0645 20%") \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647.\n- \u0644\u0648 \u0627\u0644\u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0628\u0627\u0644\u0638\u0628\u0637: price = \u0627\u0644\u0633\u0639\u0631 - \u0627\u0644\u062e\u0635\u0645\u060c originalPrice = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 62/12/224/27112026):\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 \u0628\u0631\u0627\u064a" 77.00 \u0648\u062a\u062d\u062a\u0647\u0627 "12.00-" \u062e\u0635\u0645 \u2190 price 65 \u0648 originalPrice 77 \u0648 discountAmount 12.\n  "\u062f\u0648\u0641 \u0635\u0627\u0628\u0648\u0646 90\u062c\u0645 \u0631\u0648" 45.00 \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647 \u0635\u0646\u0641 \u062a\u0627\u0646\u064a \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u2190 price 45 \u0648 originalPrice 45 \u0648 discountAmount 0 (\u0645\u0634 38).\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 50 \u0645" 77.00 \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647\u0627 \u2190 price 77 \u0648 discountAmount 0 (\u0645\u0634 43).\n'},
j4:function j4(){},
j5:function j5(){},
j6:function j6(){},
j7:function j7(){},
j8:function j8(){},
mh(b1,b2,b3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7=null,a8="isTargetCompany",a9=b1.j(0,"name"),b0=a9==null?a7:B.a.k(J.p(a9))
if(b0==null)b0=""
a9=A.J(b1.j(0,"quantity"))
s=a9==null?a7:B.c.D(a9)
if(s==null)s=1
if(s<=0)s=1
a9=A.J(b1.j(0,"price"))
r=a9==null?a7:a9
if(r==null)r=0
q=A.J(b1.j(0,"originalPrice"))
if(q==null)q=a7
a9=A.J(b1.j(0,"discountAmount"))
p=a9==null?a7:a9
if(p==null)p=0
a9=A.J(b1.j(0,"discountPercent"))
o=a9==null?a7:a9
if(o==null)o=0
a9=A.J(b1.j(0,"totalPrice"))
n=a9==null?a7:a9
if(n==null){a9=A.J(b1.j(0,"totalLinePrice"))
n=a9==null?a7:a9}m=J.M(b1.j(0,"isUnitNormalized"),!0)
if(s>1&&n!=null&&n>0&&r>0){if(Math.abs(n-r)<1.5)a9=q==null||q<=r*1.25
else a9=!1
if(a9)s=1
else{l=B.c.dI(n/r)
if(l>=1&&Math.abs(l*r-n)<1.5&&l!==s)s=l}}if(s>1&&!m){a9=n!=null
if(!(a9&&n>0&&Math.abs(r*s-n)<1.5)){if(q!=null&&q>0){if(Math.abs(r+p-q)<1.5&&r>50){r/=s
q/=s
if(p>0)p/=s}else if(r>=q*1.5)r/=s
else if(q>=1.8*r&&q>50)q/=s}else{k=!1
if(a9)if(n>0)a9=r===n||r>=n*0.95
else a9=k
else a9=k
if(a9)r/=s}if(p>=r&&p>0)p/=s}}if(q!=null&&q<=0)q=a7
j=b0.toLowerCase()
i=b1.a0(a8)&&b1.j(0,a8)!=null
h=J.M(b1.j(0,a8),!0)
a9=b3!=null
if(a9)g=B.a.h(b3,"\u0627\u062f\u0643\u0648")||B.a.h(b3,"\u0625\u062f\u0643\u0648")||B.a.h(b3.toLowerCase(),"adco")
else g=!1
f=B.a.h(j,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(j,"clorox")
if(g&&f)h=!1
if(a9)e=B.a.h(b3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(b3.toLowerCase(),"shoman")||B.a.h(b3.toLowerCase(),"shouman")
else e=!1
if(a9)d=B.a.h(b3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(b3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(b3,"\u062f\u0631\u0629")||B.a.h(b3,"\u062f\u0631\u0647")||B.a.h(b3.toLowerCase(),"dorra")||B.a.h(b3.toLowerCase(),"durra")
else d=!1
k=A.e(u.i,!1,!1)
c=k.b.test(j)
b=B.a.h(j,"\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648")||B.a.h(j,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648")||B.a.h(j,"\u0627\u0648\u063a\u0644\u0648")||B.a.h(j,"seyidoglu")
a=B.a.h(j,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j,"shoman")||B.a.h(j,"shouman")||c||b
a0=B.a.h(j,"\u0647\u0627\u064a\u0646\u0632")||B.a.h(j,"heinz")||B.a.h(j,"\u0642\u0648\u062f\u064a")||B.a.h(j,"goody")||B.a.h(j,"\u0647\u0627\u0631\u0641\u0633\u062a")||B.a.h(j,"harvest")||B.a.h(j,"\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632")||B.a.h(j,"\u0643\u0646\u0648\u0631")||B.a.h(j,"\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627")||B.a.h(j,"\u0623\u0645\u0631\u064a\u0643\u0627\u0646\u0627")
a1=!0
if(!B.a.h(j,"\u0634\u0648\u0634\u0629"))if(!B.a.h(j,"\u0634\u0648\u0634\u0647")){if(!B.a.h(j,"\u0641\u0634\u0627\u0631"))if(!B.a.h(j,"\u062d\u0628\u0648\u0628"))if(!B.a.h(j,"\u0639\u0637\u0627\u0631\u0629"))if(!B.a.h(j,"\u0639\u0637\u0627\u0631\u0647"))if(!B.a.h(j,"\u0628\u0647\u0627\u0631\u0627\u062a"))if(!B.a.h(j,"\u0628\u0630\u0648\u0631"))if(!B.a.h(j,"\u0641\u0644\u0641\u0644 \u0635"))if(!B.a.h(j,"\u0628\u0627\u0648\u062f\u0631"))if(!B.a.h(j,"\u0643\u0645\u0648\u0646"))if(!B.a.h(j,"\u0641\u0627\u0646\u064a\u0644\u064a\u0627"))if(!B.a.h(j,"\u062f\u0631\u064a\u0645"))if(!B.a.h(j,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629"))if(!B.a.h(j,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647"))if(!B.a.h(j,"\u0643\u0627\u0643\u0627\u0648"))k=B.a.h(j,"\u0630\u0631\u0629")&&!B.a.h(j,"\u0635\u0644\u0635\u0629")&&!B.a.h(j,"\u0643\u0627\u062a\u0634\u0628")&&!B.a.h(j,"\u0635\u0648\u0635")&&!B.a.h(j,"\u0645\u0631\u0628\u0649")&&!B.a.h(j,"\u0645\u0639\u062c\u0648\u0646")&&!B.a.h(j,"\u062e\u0644")&&!B.a.h(j,"\u0645\u0627\u064a\u0648\u0646\u064a\u0632")&&!B.a.h(j,"\u0637\u062d\u064a\u0646\u0629")&&!B.a.h(j,"\u062d\u0644\u0627\u0648\u0629")
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
a1=k}a2=B.a.h(j,"\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(j,"\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(j,"\u0627\u0644\u0633\u0627\u0639\u0629")||B.a.h(j,"\u0627\u0644\u0633\u0627\u0639\u0647")||B.a.h(j,"\u0631\u064a\u062d\u0627\u0646\u0629")||B.a.h(j,"\u0631\u064a\u062d\u0627\u0646\u0647")||B.a.h(j,"\u0627\u0631\u0632")||B.a.h(j,"\u0623\u0631\u0632")
if(e||d)if(a0||a1||a2)h=!1
else if(a)h=!0
if(!i)k=!(g&&f)&&!a1&&!a2
else k=!1
if(k){if(a9&&B.a.k(b3).length!==0)h=B.a.h(j,B.a.k(b3).toLowerCase())?!0:h
if(!h&&b2!=null&&b2.length!==0)for(a9=b2.length,a3=0;a3<b2.length;b2.length===a9||(0,A.z)(b2),++a3){a4=B.a.k(b2[a3]).toLowerCase()
if(a4.length!==0)k=A.P(j,a4,0)
else k=!1
if(k){h=!0
break}}if(!h)h=B.a.h(j,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(j,"\u062a\u0631\u064a\u0632\u0645")||B.a.h(j,"tresem")||B.a.h(j,"\u0643\u0644\u064a\u0631")||B.a.h(j,"clear")||B.a.h(j,"\u0623\u0643\u0633")||B.a.h(j,"\u0627\u0643\u0633")||B.a.h(j,"axe")||B.a.h(j,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(j,"rexona")||B.a.h(j,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(j,"\u0635\u0646\u0633\u0644\u0643")||B.a.h(j,"sunsilk")||B.a.h(j,"\u062f\u0648\u0641")||B.a.h(j,"dove")||B.a.h(j,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a")||B.a.h(j,"lifebuoy")||B.a.h(j,"\u0644\u0648\u0643\u0633")||B.a.h(j,"lux")||B.a.h(j,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(j,"signal")||B.a.h(j,"\u0643\u0644\u0648\u0632 \u0627\u0628")||B.a.h(j,"close up")||B.a.h(j,"\u0641\u0627\u0632\u0644\u064a\u0646")||B.a.h(j,"vaseline")||B.a.h(j,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a")||B.a.h(j,"almarai")||B.a.h(j,"\u0627\u0644\u0636\u062d\u0649")||B.a.h(j,"doha")}a9=b1.j(0,"barcode")
a9=a9==null?a7:B.a.k(J.p(a9))
if(a9==null)a9=""
k=b1.j(0,"barcodeSource")
k=k==null?a7:B.a.k(J.p(k))
if(k==null)k=""
a5=b1.j(0,"barcodeRead")
a5=a5==null?a7:B.a.k(J.p(a5))
if(a5==null)a5=""
a6=b1.j(0,"nameRead")
a6=a6==null?a7:B.a.k(J.p(a6))
return new A.N(b0,r,s,h,a9,q,p,o,k,a5,a6==null?"":a6)},
lU(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9){var s,r
if(a2==null)s=A.lW(h>0?h:g/1000)
else s=a2
if(a1==null)r=A.lV(h>0?h:g/1000)
else r=a1
return new A.bS(a0,b3,b7,b2,b4,i,b5,c,m,a9,b9,g,h,s,r,d,a6,a7,a8,a5,a3,a4,n,q,p,o,k,j,b6,b1,b8,e,l,b,b0,a,f)},
lW(a){var s="\u26a1 \u0641\u0627\u0626\u0642 \u0627\u0644\u0633\u0631\u0639\u0629 (Ultra Fast)"
if(a<=0)return s
if(a<2)return s
if(a<=3.5)return"\ud83d\udfe2 \u0645\u0645\u062a\u0627\u0632 (Excellent)"
if(a<=5)return"\ud83d\udfe1 \u0645\u0642\u0628\u0648\u0644 (Acceptable)"
return"\ud83d\udd34 \u0628\u0637\u064a\u0621 (Slow)"},
lV(a){if(a<=0)return"#00C853"
if(a<2)return"#00C853"
if(a<=3.5)return"#2E7D32"
if(a<=5)return"#F57F17"
return"#D50000"},
od(c5,c6,c7,c8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9=null,c0="durationMs",c1="durationSeconds",c2=c5.j(0,"extractedProducts"),c3=A.f([],t.c),c4=t.j
if(c4.b(c2)){s=J.a6(c2,new A.eu(c8,c7),t.O)
c3=A.o(s,s.$ti.i("w.E"))}r=c5.j(0,"unfulfilledConditions")
s=t.s
q=A.f([],s)
if(c4.b(r)){p=J.a6(r,new A.ev(),t.N)
p=p.R(0,p.$ti.i("l(w.E)").a(new A.ew()))
q=A.o(p,p.$ti.i("d.E"))}o=J.M(c5.j(0,"isHandwritten"),!0)
p=c5.j(0,"isThermalPosReceipt")
n=A.eq(p==null?!o:p)
m=J.M(c5.j(0,"isTampered"),!0)
l=J.M(c5.j(0,"isScreenCapture"),!0)
p=A.J(c5.j(0,"fraudRiskScore"))
k=p==null?b9:B.c.D(p)
if(k==null)k=o?100:0
j=c5.j(0,"fraudReasons")
i=A.f([],s)
if(c4.b(j)){p=J.a6(j,new A.ex(),t.N)
p=p.R(0,p.$ti.i("l(w.E)").a(new A.ey()))
i=A.o(p,p.$ti.i("d.E"))}if(o&&!B.b.v(i,new A.ez()))B.b.m(i,u.l)
h=typeof c5.j(0,c0)=="number"?B.c.D(A.d7(c5.j(0,c0))):c6
g=typeof c5.j(0,c1)=="number"?A.d7(c5.j(0,c1)):h/1000
f=c5.j(0,"matchedRuleIds")
e=A.f([],s)
if(c4.b(f)){c4=J.a6(f,new A.eA(),t.N)
c4=c4.R(0,c4.$ti.i("l(w.E)").a(new A.eB()))
e=A.o(c4,c4.$ti.i("d.E"))}c4=c5.j(0,"matchedRuleId")
d=c4==null?b9:B.a.k(J.p(c4))
if(d==null)d=""
if(d.length!==0&&!B.b.h(e,d))B.b.az(e,0,d)
c4=c5.j(0,"isValid")
c4=A.eq(c4==null?!1:c4)
s=c5.j(0,"receiptNumber")
s=s==null?b9:J.p(s)
if(s==null)s=""
p=A.J(c5.j(0,"targetCompanyTotal"))
if(p==null)p=b9
if(p==null)p=0
c=c5.j(0,"receiptDate")
c=c==null?b9:J.p(c)
if(c==null)c=""
b=A.rY(c5.j(0,"receiptTime"))
a=c5.j(0,"storeChainDetected")
a=a==null?b9:J.p(a)
if(a==null){a=c5.j(0,"store_chain_detected")
a=a==null?b9:J.p(a)}if(a==null)a=""
a0=c5.j(0,"branchDetected")
a0=a0==null?b9:J.p(a0)
if(a0==null){a0=c5.j(0,"branch_detected")
a0=a0==null?b9:J.p(a0)}if(a0==null)a0=""
a1=c5.j(0,"isBranchMatched")
a1=A.eq(a1==null?!0:a1)
a2=c5.j(0,"message")
a2=a2==null?b9:J.p(a2)
if(a2==null)a2=""
a3=c5.j(0,"kpiRating")
a3=a3==null?b9:J.p(a3)
a4=c5.j(0,"kpiColorHex")
a4=a4==null?b9:J.p(a4)
a5=A.J(c5.j(0,"chancesEarned"))
a5=a5==null?b9:B.c.D(a5)
if(a5==null)a5=1
a6=c5.j(0,"matchedRuleTitle")
a6=a6==null?b9:J.p(a6)
if(a6==null)a6=""
a7=c5.j(0,"matchedRewardValue")
a7=a7==null?b9:J.p(a7)
if(a7==null)a7=""
a8=A.J(c5.j(0,"matchedRewardAmount"))
if(a8==null)a8=b9
if(a8==null)a8=0
a9=c5.j(0,"matchedRewardType")
a9=a9==null?b9:J.p(a9)
if(a9==null)a9=""
b0=c5.j(0,"storeId")
b0=b0==null?b9:J.p(b0)
if(b0==null){b0=c5.j(0,"store_id")
b0=b0==null?b9:J.p(b0)}if(b0==null)b0=""
b1=c5.j(0,"posNumber")
b1=b1==null?b9:J.p(b1)
if(b1==null){b1=c5.j(0,"pos_number")
b1=b1==null?b9:J.p(b1)}if(b1==null)b1=""
b2=c5.j(0,"taxNumber")
b2=b2==null?b9:J.p(b2)
if(b2==null){b2=c5.j(0,"tax_number")
b2=b2==null?b9:J.p(b2)}if(b2==null)b2=""
b3=c5.j(0,"commercialReg")
b3=b3==null?b9:J.p(b3)
if(b3==null){b3=c5.j(0,"commercial_reg")
b3=b3==null?b9:J.p(b3)}if(b3==null)b3=""
b4=c5.j(0,"hotline")
b4=b4==null?b9:J.p(b4)
if(b4==null)b4=""
b5=c5.j(0,"branchAddress")
b5=b5==null?b9:J.p(b5)
if(b5==null){b5=c5.j(0,"branch_address")
b5=b5==null?b9:J.p(b5)}if(b5==null)b5=""
b6=c5.j(0,"pipelineTierUsed")
b6=b6==null?b9:J.p(b6)
if(b6==null)b6="fast_tier"
b7=A.J(c5.j(0,"aiDurationMs"))
b7=b7==null?b9:B.c.D(b7)
if(b7==null)b7=0
b8=A.J(c5.j(0,"dartDurationMs"))
b8=b8==null?b9:B.c.D(b8)
return A.lU(b7,b5,a0,a5,b3,b8==null?0:b8,h,g,c3,i,k,b4,a1,o,l,m,n,c4,a4,a3,a8,a9,a7,d,e,a6,a2,b6,b1,c,s,b,a,b0,p,b2,q)},
N:function N(a,b,c,d,e,f,g,h,i,j,k){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k},
fd:function fd(a){this.a=a},
bS:function bS(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=n
_.ax=o
_.ay=p
_.ch=q
_.CW=r
_.cx=s
_.cy=a0
_.db=a1
_.dx=a2
_.dy=a3
_.fr=a4
_.fx=a5
_.fy=a6
_.go=a7
_.id=a8
_.k1=a9
_.k2=b0
_.k3=b1
_.k4=b2
_.ok=b3
_.p1=b4
_.p2=b5
_.p3=b6
_.p4=b7},
eu:function eu(a,b){this.a=a
this.b=b},
ev:function ev(){},
ew:function ew(){},
ex:function ex(){},
ey:function ey(){},
ez:function ez(){},
eA:function eA(){},
eB:function eB(){},
eC:function eC(){},
cG(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4){return A.pN(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4)},
pN(h0,h1,h2,h3,h4,h5,h6,h7,h8,h9,i0,i1,i2,i3,i4,i5,i6,i7,i8,i9,j0,j1,j2,j3){var s=0,r=A.de(t.A),q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6,g7,g8,g9
var $async$cG=A.dg(function(j4,j5){if(j4===1)return A.d8(j5,r)
for(;;)switch(s){case 0:g9={}
g9.a=h7
p=A.mE(i8,i6)
o=new A.e1()
$.kS()
o.bB()
n=g9.b=A.od(A.pJ(h0),j2.gbp(),p.a,j3)
p=n.dy
if(p||!n.fr||n.fx||n.fy){m=A.by(n.z,!0,t.N)
if(p){if(!B.b.h(m,u.l))B.b.az(m,0,u.l)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u062d\u0635\u0631\u0627\u064b \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."}else if(n.fx){if(!B.b.h(m,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645"))B.b.az(m,0,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0648\u062c\u0648\u062f \u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u0634\u0637\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0648\u0627\u0644\u0623\u0633\u0639\u0627\u0631."}else if(n.fy){if(!B.b.h(m,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629"))B.b.az(m,0,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629. \u064a\u0631\u062c\u0649 \u062a\u0635\u0648\u064a\u0631 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0631\u0642\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0645\u0628\u0627\u0634\u0631\u0629."}else if(!n.fr){if(!B.b.h(m,u.b))B.b.az(m,0,u.b)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0645\u0639\u062a\u0645\u062f."}else l=""
n=n.ce(0,!1,l.length!==0?l:n.y,m)
g9.b=n
p=n}else p=n
k=!h2
if(k){j=B.a.k(p.b)
i=B.a.h(j,"+")||B.a.h(j," + ")||B.a.h(j," \u0648 ")||B.a.h(j," AND ")||B.a.h(j," and ")
h=p.y
g=B.a.h(h,"\u0628\u0648\u0646\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646\u0627\u062a \u0645\u062f\u0645\u062c\u0629")||B.a.h(h,"\u0641\u0627\u062a\u0648\u0631\u062a\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a")||B.a.h(h,"\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629")
h=p.z
f=B.b.v(h,new A.jd())
if(!i)e=g&&p.a||f
else e=!0
if(e){m=A.by(h,!0,t.N)
if(!B.b.h(m,u.d))B.b.az(m,0,u.d)
n=p.ce(0,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0639\u0645\u0644\u064a\u0629: \u063a\u064a\u0631 \u0645\u0633\u0645\u0648\u062d \u0628\u062f\u0645\u062c \u0623\u0648 \u062a\u062c\u0645\u064a\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644 \u0644\u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0642\u064a\u0645\u0629 \u0627\u0644\u0639\u0631\u0636. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629.",m)
g9.b=n
p=n}}d=p.a
if(k&&i0>1&&J.ap(p.f)){n=p.aw(A.pL(p.f))
g9.b=n
p=n}g9.c=null
c=A.nu(j3)
k=A.r(h7)
h=k.i("al<2>")
e=t.N
h=A.lb(new A.al(h7,h),h.i("c(d.E)").a(new A.je()),h.i("d.E"),e)
b=A.r(h)
a=b.i("u<d.E>")
a0=A.bx(new A.u(h,b.i("l(d.E)").a(new A.jf()),a),a.i("d.E"))
if(c&&J.ap(p.f)){h=J.a6(p.f,new A.jq(a0),t.O)
a1=A.o(h,h.$ti.i("w.E"))
n=p.aw(a1)
g9.b=n
p=n}a2=B.a.h(j3,"\u0627\u062f\u0643\u0648")||B.a.h(j3,"\u0625\u062f\u0643\u0648")||B.a.h(j3.toLowerCase(),"adco")
if(a2&&J.ap(p.f)){h=J.a6(p.f,new A.jx(),t.O)
a1=A.o(h,h.$ti.i("w.E"))
p=g9.b=p.aw(a1)}a3=B.a.h(j3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j3.toLowerCase(),"shoman")||B.a.h(j3.toLowerCase(),"shouman")
a4=B.a.h(j3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(j3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(j3,"\u062f\u0631\u0629")||B.a.h(j3,"\u062f\u0631\u0647")||B.a.h(j3.toLowerCase(),"dorra")||B.a.h(j3.toLowerCase(),"durra")
h=!a3
if((!h||a4)&&J.ap(p.f)){b=J.a6(p.f,new A.jy(),t.O)
a1=A.o(b,b.$ti.i("w.E"))
n=g9.b=p.aw(a1)
if(!J.dm(n.f,new A.jz()))g9.b=n.dr(0,"","",B.f,"",0)}if(h8.length!==0)a5=h8
else{p=A.f([],t.d)
for(k=new A.a8(h7,k.i("a8<1,2>")).gu(0);k.l();){a6=k.d
p.push(new A.b0(a6.a,a6.b))}a5=p}a7=A.q6(new A.jA(g9,a5))
s=i6.length!==0&&J.ap(g9.b.f)?3:4
break
case 3:s=5
return A.c8(A.dX(a5,g9.b.f,i6,g9.c),$async$cG)
case 5:a8=j5
p=g9.b
if(a8!==p.f)g9.b=p.aw(a8)
case 4:s=A.cA(i6)&&J.ap(g9.b.f)?6:7
break
case 6:s=8
return A.c8(A.cz(i6,g9.b.f),$async$cG)
case 8:i6=j5
case 7:p=j0==="consuming"
if(p){a9=J.dm(i6,A.nw())
k=g9.b
if(!a9){b=A.f([],t.c)
for(a=J.E(g9.b.f);a.l();){b0=a.gp()
if(b0.d)b.push(b0.af(!1))
else b.push(b0)}a=A.o(g9.b.z,e)
a.push("\u062a\u0639\u0630\u0631 \u0627\u062d\u062a\u0633\u0627\u0628 \u0627\u0644\u0647\u062f\u0627\u064a\u0627: \u062d\u0645\u0644\u0629 \u0634\u0631\u0627\u0626\u062d \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0627 \u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0642\u0627\u0639\u062f\u0629 \u0625\u0646\u0641\u0627\u0642\u060c \u0648\u0644\u0627 \u062a\u064f\u062d\u062a\u0633\u0628 \u0625\u0634\u0627\u0631\u0629 \u0627\u0644\u0634\u0631\u0643\u0629 \u0628\u062f\u064a\u0644\u0627\u064b \u0639\u0646 \u0630\u0644\u0643.")
g9.b=k.dq(0,b,!1,0,a)}else{b1=A.pr(k.f,i6)
b2=A.pE(b1,i6,j0)
g9.b=g9.b.de(b1,b2.a)}}if(!p){p=g9.b
k=c||a2||!h||a4
g9.b=p.bo(A.pK(k,p.f,p.c))}b3=A.et(j0)!=="consuming"&&A.mB(i6)
b4=0
if(g9.b.a){p=J.V(i6)
b5=p.gS(i6)?A.lj(h3,!0,B.l,i2,i6,g9.b,j0):A.f([],t.q)
k=J.ab(b5)
b6=k.v(b5,new A.jB())
b7=k.gS(b5)
if(b6){b8=k.V(b5,0,new A.jC(),t.S)
b4=b8>0?b8:1
if(!(b3&&i2<=1)&&i2>0&&b4>i2)b4=i2}else if(b7){b8=k.V(b5,0,new A.jD(),t.S)
b4=b8>0?b8:1
if(i2>0&&b4>i2)b4=i2}else if(!p.gS(i6)){b9=1
if(i3>0&&g9.b.c>=i3){if(h3)p=i4==="spend"||i4==="both"
else p=!1
if(p){c0=B.c.cj(g9.b.c/i3)
b9=c0>0?c0:1
if(i2>0&&b9>i2)b9=i2}}if(h3)p=i4==="quantity"||i4==="both"
else p=!1
c1=1
if(p){p=J.bR(g9.b.f,new A.jg())
c2=A.o(p,p.$ti.i("d.E"))
c3=B.b.V(c2,0,new A.jh(),t.S)
if(c3>1)c1=i2>0&&c3>i2?i2:c3}if(i4==="quantity")b4=c1
else b4=i4==="spend"?b9:Math.max(c1,b9)
if(b4<=0){b4=g9.b.ay
b4=b4>0?b4:1}if(i2>0&&b4>i2)b4=i2}}b4=A.t4(b4,h3,b3,i2)
n=g9.b.d9(b4)
g9.b=n
if(g9.a.a!==0&&J.ap(n.f)){p=J.a6(g9.b.f,new A.ji(g9,a5,a7),t.O)
c4=A.o(p,p.$ti.i("w.E"))
n=g9.b.aw(c4)
g9.b=n
c5=J.bR(n.f,new A.jj()).V(0,0,new A.jk(),t.i)
p=g9.b
if(c5>p.c)g9.b=p.bo(c5)}c6=A.mL(g9.b.b).length===0?g9.b.k1:""
c7=new A.jc(g9,h5,h6,c6)
if(i7.length!==0){p=t.dj
c8=A.pU(g9.b.b,i7,p)
if(c8==null)c8=A.pV(c6,i7,p)
if(c8!=null&&B.a.k(c8.F("branchName")).length!==0){p=g9.b
c9=p.w
k=c8.F("branchName")
h=B.a.k(c9).length!==0&&c9!==c8.F("branchName")
b=g9.b.y
if(h){h=c8.F("branchName")
h=A.n(b,c9,h)}else h=b
g9.b=p.dd(k,h)}}else c8=null
if(i7.length!==0){p=g9.b
d0=A.b_(p.b+" "+p.w+" "+p.y+" "+p.r,!0)
p=i7.length
k=t.f
h=t.z
b=c8!=null
d2=0
for(;;){if(!(d2<i7.length)){d1=c8
break}d3=i7[d2]
if(b){d1=c8
break}a=d3.a
b0=a.j(0,"receiptSignature")==null?null:new A.bH(A.ag(k.a(a.j(0,"receiptSignature")),e,h))
if(b0==null)b0=null
else{b0=b0.a.j(0,"storeId")
b0=B.a.k(A.j(b0==null?"":b0))}d4=A.b_(B.a.k(b0==null?"":b0),!0)
a=a.j(0,"branchCode")
d5=A.b_(B.a.k(B.a.k(A.j(a==null?"":a))),!0)
if(d4.length!==0&&d4!=="0"){d6=A.e("(?:Store|\u0627\u0644\u0645\u062a\u062c\u0631|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dl(d4)+"\\b|[\\/\\-_]"+A.dl(d4)+"[\\/\\-_]",!1,!1)
if(!d6.b.test(d0))d7=A.P(d0,"/"+d4+"/",0)
else d7=!0}else d7=!1
if(!d7&&d5.length!==0&&d5!=="0"&&d5!=="DEF"){d8=A.e("(?:Store|\u0643\u0648\u062f|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dl(d5)+"\\b|[\\/\\-_]"+A.dl(d5)+"[\\/\\-_]",!1,!1)
if(!d8.b.test(d0))a=A.P(d0,"/"+d5+"/",0)
else a=!0
if(a)d7=!0}if(d7){d1=d3
break}i7.length===p||(0,A.z)(i7);++d2}if(d1!=null){d9=A.m0(d1.F("branchName"),h4)
e0=i1||h4.length===0||d9!=null
e1=d9==null?d1.F("branchName"):d9
p=g9.b
e2=p.w
if(e0){e3=!p.x
if(e3&&B.a.h(p.y,"\u0641\u0631\u0639"))d=!0
k=d1.F("retailChainName").length!==0?d1.F("retailChainName"):g9.b.r
if(e3){h=g9.b
b=i3>0?i3:0
if(h.c>=b)h=J.dn(i6)||J.ap(g9.b.f)||g9.b.ch.length!==0
else h=!1}else h=g9.b.a
if(e3){b=g9.b.y
if(B.a.h(b,"\u0641\u0631\u0639"))b="\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f ("+e1+")."}else{b=g9.b.y
if(e2.length!==0)b=A.n(b,e2,e1)}g9.b=p.dn(e1,!0,h,b,k)}else g9.b=p.di(e1,!1,d1.F("retailChainName").length!==0?d1.F("retailChainName"):g9.b.r)}}if(h4.length!==0){e4=B.a.k(g9.b.w)
e5=A.kY(e4)
e6=A.m0(e4,h4)
e7=c7.$0()
if(e7!=null){p=g9.b
k=p.z
h=A.x(k)
b=h.i("u<1>")
k=A.o(new A.u(k,h.i("l(1)").a(new A.jl()),b),b.i("d.E"))
g9.b=p.cd(e7,!0,k)}else if(e6!=null)g9.b=g9.b.dc(e6,!0)
else if(!i1&&e5.length!==0)g9.b=g9.b.df(!1,!1)}p=g9.b.w
if(B.a.h(p,"(")||B.a.h(p,")")){e8=B.a.k(p)
for(;;){if(!(B.a.B(e8,"(")&&B.a.aa(e8,")")&&B.a.a8("(",e8).gn(0)>1))break
e8=B.a.k(B.a.L(e8,1,e8.length-1))}for(;;){if(!(B.a.B(e8,"(")&&B.a.a8("(",e8).gn(0)>B.a.a8(")",e8).gn(0)))break
e8=B.a.k(B.a.H(e8,1))}for(;;){if(!(B.a.aa(e8,")")&&B.a.a8(")",e8).gn(0)>B.a.a8("(",e8).gn(0)))break
e8=B.a.k(B.a.L(e8,0,e8.length-1))}g9.b=g9.b.d8(e8)}if(h5.length!==0){e7=c7.$0()
if(e7!=null&&g9.b.w!==e7){p=g9.b
k=p.z
h=A.x(k)
b=h.i("u<1>")
k=A.o(new A.u(k,h.i("l(1)").a(new A.jm()),b),b.i("d.E"))
g9.b=p.cd(e7,!0,k)}}p=B.a.a3(i9,A.e("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
k=A.x(p)
h=k.i("C<1,c>")
h=new A.C(p,k.i("c(1)").a(new A.jn()),h).R(0,h.i("l(w.E)").a(new A.jo()))
e9=A.o(h,h.$ti.i("d.E"))
p=B.a.k(g9.b.r)
f0=e9.length===0||B.b.v(e9,new A.jp(p.toLowerCase()))
p=g9.b
if(p.x&&f0){p=p.z
k=A.x(p)
h=k.i("u<1>")
f1=A.o(new A.u(p,k.i("l(1)").a(new A.jr()),h),h.i("d.E"))
p=f1.length===0
if(p&&g9.b.z.length!==0)d=!0
if(p)f2=i3>0&&g9.b.c<i3
else f2=!0
p=g9.b
k=!f2
if(k){h=p.y
h=B.a.h(h,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")||B.a.h(h,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629")}else h=!1
g9.b=p.dj(k,h?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d.":p.y,f1)}s=A.cA(i6)&&J.ap(g9.b.f)?9:10
break
case 9:s=11
return A.c8(A.cz(i6,g9.b.f),$async$cG)
case 11:i6=j5
case 10:p=J.V(i6)
if(p.gS(i6)&&J.ap(g9.b.f)){f3=A.lj(h3,!1,B.l,null,i6,g9.b,j0)
k=J.V(f3)
if(k.gS(f3)){f4=A.t1(f3)
h=g9.b
if(f4>h.c)g9.b=h.bo(f4)
h=p.X(i6,new A.js())
b=h.$ti
a=t.i
f5=new A.b6(h,b.i("t(1)").a(new A.jt()),b.i("b6<1,t>")).V(0,i3,new A.ju(),a)
b=g9.b
h=f5<=0||b.c>=f5
f1=A.pO(b.z,h)
if(f1.length===0)f2=f5>0&&g9.b.c<f5||!g9.b.x
else f2=!0
f6=k.gE(f3)
h=g9.b
b=!f2
b0=f6.a
f7=b0.b
e=k.ac(f3,new A.jv(),e).I(0," + ")
a=k.V(f3,0,new A.jw(),a)
k=b?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0639\u0631\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a \u0628\u0646\u062c\u0627\u062d ("+f7+").":g9.b.y
g9.b=h.dt(b,a,b0.at,e,b0.a,f7,k,f1)}}if(o.b==null)o.b=$.dV.$0()
f8=o.gbp()
if(j2.b==null)j2.b=$.dV.$0()
f9=j2.gbp()
g0=f9/1000
if(B.a.k(i9).length!==0&&!i1&&h4.length!==0){k=g9.b
if(!k.x){g1=k.w
g1=B.a.k(g1).length!==0?g1:"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f"
q=k.ds(h1,f8,f9,g0,!1,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 ("+g1+") \u0628\u064a\u0646\u0645\u0627 \u0627\u0644\u0639\u0631\u0636 \u0633\u0627\u0631\u064d \u062d\u0635\u0631\u064a\u0627\u064b \u0641\u064a \u0641\u0631\u0648\u0639: ["+B.b.I(h4,"\u060c ")+"].",i5)
s=1
break}}k=j1==null
if(!k||h9!=null){g2=B.a.k(g9.b.d)
if(g2.length!==0){g3=A.rW(g2,h9,j1)
if(g3!=null){g4=k?null:A.dj(j1)
if(g4!=null&&A.kp(g3)<A.kp(g4)){g5=k?null:A.dj(j1)
g6=g5==null?"":""+A.ax(g5)+"/"+A.ay(g5)+"/"+A.a9(g5)
q=g9.b.cf(h1,f8,f9,g0,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g2+") \u0623\u0642\u062f\u0645 \u0645\u0646 \u062a\u0627\u0631\u064a\u062e \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g6+"). \u0627\u0644\u0634\u0631\u0627\u0621 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644 \u0628\u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=h9==null
g7=k?null:A.dj(h9)
if(g7!=null&&A.kp(g3)>A.kp(g7)){g5=k?null:A.dj(h9)
g8=g5==null?"":""+A.ax(g5)+"/"+A.ay(g5)+"/"+A.a9(g5)
q=g9.b.cf(h1,f8,f9,g0,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g2+") \u0645\u062a\u0623\u062e\u0631 \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0646\u0647\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g8+"). \u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0646\u062a\u0647\u0649 \u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=B.a.b3(B.d.t(A.ax(g3)),2,"0")
h=B.a.b3(B.d.t(A.ay(g3)),2,"0")
g9.b=g9.b.da(k+"/"+h+"/"+A.a9(g3))}}}if(d)g9.b=A.pP(g9.b,p.gS(i6),i3)
q=g9.b.dl(h1,f8,f9,g0,i5)
s=1
break
case 1:return A.d9(q,r)}})
return A.da($async$cG,r)},
pP(a,b,c){var s,r
if(a.a||!a.x||a.z.length!==0||c<=0||a.c>=c)return a
s=new A.jF()
r="\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 "+A.j(s.$1(a.c))+" \u062c.\u0645\u060c \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 "+A.j(s.$1(c))+" \u062c.\u0645."
return a.dh(r,b?null:A.f([r],t.s))},
pM(a){var s,r
if(B.a.h(a,"\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649")||B.a.h(a,"\u0623\u0642\u0644 \u0645\u0646"))return!0
s=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
r=A.n(s,"\u0649","\u064a")
s=A.e("(^|[^\\u0621-\\u064A])[\u0648\u0641]?(\u0627\u0644\u062d\u062f|\u0644\u0644\u062d\u062f|\u0628\u0627\u0644\u062d\u062f|\u0644\u062d\u062f|\u0628\u062d\u062f|\u062d\u062f)\\s+(\u0627\u0644)?\u0627\u062f\u0646\u064a",!0,!1)
if(!s.b.test(r))return!1
return!B.b.v(B.a9,B.a.gd6(r))},
pO(a,b){var s=A.x(a),r=s.i("u<1>")
s=A.o(new A.u(a,s.i("l(1)").a(new A.jE(b)),r),r.i("d.E"))
return s},
pK(a,b,c){var s,r,q,p=A.f([],t.c)
for(s=J.E(b);s.l();){r=s.gp()
if(r.d)p.push(r)}q=B.b.V(p,0,new A.j9(),t.i)
if(q>c||a)return q
return p.length!==0&&B.b.ag(p,new A.ja())&&c-q>0.005?q:c},
pL(a){var s,r,q,p,o,n,m,l,k,j,i=J.V(a)
if(i.gn(a)<=1)return a
s=A.f([],t.c)
for(r=0;r<i.gn(a);++r){q=i.j(a,r)
if(s.length!==0){p=B.b.gaA(s)
o=B.a.k(q.a)
n=B.a.k(p.a)
m=q.e
l=m.length===0
k=!l&&m===p.e
j=q.c===p.c
m=!1
if(o.toLowerCase()===n.toLowerCase())if(Math.abs(q.b-p.b)<0.01){if(!k)o=l&&p.e.length===0
else o=!0
o=o&&j}else o=m
else o=m
if(o)continue}B.b.m(s,q)}return s},
pJ(b5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=null,b4=B.a.k(b5)
if(J.lR(b4,"```json"))b4=J.lS(b4,7)
else if(J.lR(b4,"```"))b4=J.lS(b4,3)
if(J.o6(b4,"```"))b4=J.lT(b4,0,J.a0(b4)-3)
b4=J.ob(b4)
r=J.o9(b4,"{")
q=J.oa(b4,"}")
if(r!==-1&&q!==-1&&q>r)b4=J.lT(b4,r,q+1)
try{p=A.ag(t.f.a(B.h.aG(b4,b3)),t.N,t.z)
return p}catch(o){s=A.pI(b4)
if(s!=null)return s
n=A.e('"isValid"\\s*:\\s*(true|false)',!1,!1).G(b5)
m=A.e('"receiptNumber"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
l=A.e('"targetCompanyTotal"\\s*:\\s*([\\d\\.]+)',!0,!1).G(b5)
k=A.e('"receiptDate"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
j=A.e('"receiptTime"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
i=A.e('"storeChainDetected"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
h=A.e('"branchDetected"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
g=A.e('"isBranchMatched"\\s*:\\s*(true|false)',!1,!1).G(b5)
f=A.e('"message"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
e=A.e('"matchedRuleId"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
d=A.e('"matchedRuleTitle"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
c=A.e('"matchedRewardValue"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
b=A.e('"matchedRewardAmount"\\s*:\\s*([\\d\\.]+)',!0,!1).G(b5)
a=A.e('"matchedRewardType"\\s*:\\s*"([^"]*)"',!0,!1).G(b5)
p=n==null
if(p)a0=b3
else{a0=n.b
if(1>=a0.length)return A.a(a0,1)
a0=a0[1]
a0=a0==null?b3:a0.toLowerCase()}if(m==null)a1=b3
else{a1=m.b
if(1>=a1.length)return A.a(a1,1)
a1=a1[1]}if(a1==null)a1=""
if(l==null)a2=b3
else{a2=l.b
if(1>=a2.length)return A.a(a2,1)
a2=a2[1]}a2=A.lc(a2==null?"":a2)
if(a2==null)a2=0
if(k==null)a3=b3
else{a3=k.b
if(1>=a3.length)return A.a(a3,1)
a3=a3[1]}if(a3==null)a3=""
if(j==null)a4=b3
else{a4=j.b
if(1>=a4.length)return A.a(a4,1)
a4=a4[1]}if(a4==null)a4=""
if(i==null)a5=b3
else{a5=i.b
if(1>=a5.length)return A.a(a5,1)
a5=a5[1]}if(a5==null)a5=""
if(h==null)a6=b3
else{a6=h.b
if(1>=a6.length)return A.a(a6,1)
a6=a6[1]}if(a6==null)a6=""
if(g==null)a7=b3
else{a7=g.b
if(1>=a7.length)return A.a(a7,1)
a7=a7[1]
a7=a7==null?b3:a7.toLowerCase()}if(f==null)a8=b3
else{a8=f.b
if(1>=a8.length)return A.a(a8,1)
a8=a8[1]}if(a8==null){if(p)p=b3
else{p=n.b
if(1>=p.length)return A.a(p,1)
p=p[1]
p=p==null?b3:p.toLowerCase()}p=p==="true"?"\u062a\u0645\u062a \u0642\u0631\u0627\u0621\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0646\u062c\u0627\u062d":"\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u063a\u064a\u0631 \u0645\u0637\u0627\u0628\u0642\u0629 \u0644\u0644\u0634\u0631\u0648\u0637"}else p=a8
if(e==null)a8=b3
else{a8=e.b
if(1>=a8.length)return A.a(a8,1)
a8=a8[1]}if(a8==null)a8=""
if(d==null)a9=b3
else{a9=d.b
if(1>=a9.length)return A.a(a9,1)
a9=a9[1]}if(a9==null)a9=""
if(c==null)b0=b3
else{b0=c.b
if(1>=b0.length)return A.a(b0,1)
b0=b0[1]}if(b0==null)b0=""
if(b==null)b1=b3
else{b1=b.b
if(1>=b1.length)return A.a(b1,1)
b1=b1[1]}b1=A.lc(b1==null?"":b1)
if(b1==null)b1=0
if(a==null)b2=b3
else{b2=a.b
if(1>=b2.length)return A.a(b2,1)
b2=b2[1]}if(b2==null)b2=""
return A.bi(["isValid",a0==="true","receiptNumber",a1,"targetCompanyTotal",a2,"receiptDate",a3,"receiptTime",a4,"storeChainDetected",a5,"branchDetected",a6,"isBranchMatched",a7!=="false","message",p,"matchedRuleId",a8,"matchedRuleTitle",a9,"matchedRewardValue",b0,"matchedRewardAmount",b1,"matchedRewardType",b2,"extractedProducts",A.f([],t.c7),"unfulfilledConditions",A.f([],t.s)],t.N,t.z)}},
pI(a){var s,r,q,p,o,n,m,l,k,j,i
try{k=A.e(",\\s*([\\}\\]])",!0,!1)
s=A.n(a,k,"$1")
r=0
q=0
p=!1
o=!1
n=0
for(;;){k=n
j=J.a0(s)
if(typeof k!=="number")return k.b9()
if(!(k<j))break
A:{m=J.bf(s,n)
if(o){o=!1
break A}if(J.M(m,"\\")){o=!0
break A}if(J.M(m,'"')){p=!p
break A}if(!p){if(J.M(m,"{")){k=r
if(typeof k!=="number")return k.aM()
r=k+1}if(J.M(m,"}")){k=r
if(typeof k!=="number")return k.bb()
r=k-1}if(J.M(m,"[")){k=q
if(typeof k!=="number")return k.aM()
q=k+1}if(J.M(m,"]")){k=q
if(typeof k!=="number")return k.bb()
q=k-1}}}k=n
if(typeof k!=="number")return k.aM()
n=k+1}l=new A.bC(A.j(s))
if(p)l.a+='"'
for(;;){k=q
if(typeof k!=="number")return k.ad()
if(!(k>0))break
l.a+="]"
k=q
if(typeof k!=="number")return k.bb()
q=k-1}for(;;){k=r
if(typeof k!=="number")return k.ad()
if(!(k>0))break
l.a+="}"
k=r
if(typeof k!=="number")return k.bb()
r=k-1}k=l.a
k=A.ag(t.f.a(B.h.aG(k.charCodeAt(0)==0?k:k,null)),t.N,t.z)
return k}catch(i){return null}},
jd:function jd(){},
je:function je(){},
jf:function jf(){},
jq:function jq(a){this.a=a},
jb:function jb(a){this.a=a},
jx:function jx(){},
jy:function jy(){},
jz:function jz(){},
jA:function jA(a,b){this.a=a
this.b=b},
jB:function jB(){},
jC:function jC(){},
jD:function jD(){},
jg:function jg(){},
jh:function jh(){},
ji:function ji(a,b,c){this.a=a
this.b=b
this.c=c},
jj:function jj(){},
jk:function jk(){},
jc:function jc(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jl:function jl(){},
jm:function jm(){},
jn:function jn(){},
jo:function jo(){},
jp:function jp(a){this.a=a},
jr:function jr(){},
js:function js(){},
jt:function jt(){},
ju:function ju(){},
jv:function jv(){},
jw:function jw(){},
jF:function jF(){},
jE:function jE(a){this.a=a},
j9:function j9(){},
ja:function ja(){},
m9(a){var s,r,q,p,o,n,m,l,k=t.N,j=A.H(k),i=A.Y(k,t.C)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.z)(a),++r){q=A.af(a[r])
if(q.length===0)continue
j.m(0,B.b.gE(q))
for(p=A.x(q),o=p.i("bD<1>"),n=new A.bD(q,1,null,o),n.cB(q,1,null,p.c),n=new A.am(n,n.gn(0),o.i("am<w.E>")),o=o.i("w.E");n.l();){p=n.d
if(p==null)p=o.a(p)
if(p.length>=3){m=$.a_()
m=m.b.test(p)}else m=!0
if(m)continue
m=i.j(0,p)
if(m==null){m=A.H(k)
i.q(0,p,m)
p=m}else p=m
p.m(0,B.b.gE(q))}}k=A.H(k)
for(s=new A.a8(i,i.$ti.i("a8<1,2>")).gu(0);s.l();){l=s.d
p=l.b
if(p.gn(p)>=2)k.m(0,l.a)}return new A.bV(j,k)},
l1(a){var s=A.bt(a),r=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.n(s,r,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.e("[^\u0600-\u06ffa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.e("[\u064b-\u065f\u0670\u0640]",!0,!1)
s=A.n(s,r,"")
r=A.e("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
bt(a){var s,r,q
for(s=new A.dZ(a),r="";s.l();){q=s.d
if(q>=1632&&q<=1641)r+=A.a1(48+q-1632)
else r=q>=1776&&q<=1785?r+A.a1(48+q-1776):r+A.a1(q)}return r.charCodeAt(0)==0?r:r},
af(a){var s=t.U
s=A.o(new A.u(A.f(A.l1(a).split(" "),t.s),t.Q.a(new A.eS()),s),s.i("d.E"))
return s},
f6(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<4||b.length<4)return!1
r=b.length
if(Math.abs(s-r)>1)return!1
q=r>s
p=s>r
o=0
n=0
m=0
for(;;){if(!(o<s&&n<r))break
A:{if(!(o<s))return A.a(a,o)
l=a[o]
if(!(n<r))return A.a(b,n)
if(l===b[n]){++o;++n
break A}++m
if(m>1)return!1
if(p)++o
else{++n
o=q?o:o+1}}}return m+(s-o+(r-n))===1},
l2(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<3||b.length<3)return!1
r=$.a_().b
if(!r.test(a))r=r.test(b)
else r=!0
if(r)return!1
r=b.length
if(s===r){for(q=-1,p=0;p<s;++p){o=a[p]
if(!(p<r))return A.a(b,p)
if(o===b[p])continue
if(q>=0)return!1
q=p}if(q<0)return!1
if(!(q<s))return A.a(a,q)
s=a[q]
if(!(q<r))return A.a(b,q)
n=A.l9([s,b[q]],t.N)
return n.a===2&&n.h(0,"\u0648")&&n.h(0,"\u064a")}if(Math.abs(s-r)!==1)return!1
s=s>r
m=s?a:b
l=s?b:a
for(s=m.length,p=0;p<s;++p){if(!B.aK.h(0,m[p]))continue
if(B.a.L(m,0,p)+B.a.H(m,p+1)===l)return!0}return!1},
m2(a){return new A.bm(A.op(a),t.c3)},
op(a){return function(){var s=a
var r=0,q=1,p=[],o,n
return function $async$m2(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:o=s.length,n=0
case 2:if(!(n<o)){r=4
break}r=s[n]==="\u0648"?5:6
break
case 5:r=7
return b.b=B.a.L(s,0,n)+"\u064a"+B.a.H(s,n+1),1
case 7:case 6:r=s[n]==="\u064a"?8:9
break
case 8:r=10
return b.b=B.a.L(s,0,n)+"\u0648"+B.a.H(s,n+1),1
case 10:case 9:case 3:++n
r=2
break
case 4:return 0
case 1:return b.c=p.at(-1),3}}}},
m7(a){var s,r,q,p,o,n=a.length
if(!B.aI.h(0,n))return!1
s=A.e("^\\d+$",!0,!1)
if(!s.b.test(a))return!1
for(r=n-2,q=0,p=3;r>=0;--r,p=4-p)q+=(a.charCodeAt(r)-48)*p
o=B.d.aj(10-B.d.aj(q,10),10)
s=n-1
if(!(s>=0))return A.a(a,s)
return o===a.charCodeAt(s)-48},
ot(a,b){var s,r,q,p=a.length,o=b.length
if(p!==o||p<8)return!1
s=A.e("^\\d+$",!0,!1)
if(s.b.test(a)){s=A.e("^\\d+$",!0,!1)
s=!s.b.test(b)}else s=!0
if(s)return!1
for(r=0,q=0;q<p;++q){s=a[q]
if(!(q<o))return A.a(b,q)
if(s!==b[q]){++r
s=r>1}else s=!1
if(s)return!1}return r===1},
ou(a,b){var s,r,q,p=A.e("^\\d{14}$",!0,!1)
if(p.b.test(a)){p=A.e("^\\d{13}$",!0,!1)
p=!p.b.test(b)}else p=!0
if(p)return!1
for(p=a.length,s=0;s<p;s=r){r=s+1
q=A.j0(s,r,p)
if(a.substring(0,s)+a.substring(q)===b)return!0}return!1},
os(a,b){return $.nB().a8(0,A.bt(b)).v(0,new A.f5(a))},
m8(a,b){var s,r,q,p=A.af(a),o=A.af(b)
if(p.length===0||o.length===0)return!1
s=B.b.gE(p)
r=B.b.gE(o)
q=!0
if(s!==r)if(!A.f6(s,r))if(!A.fb(s,r))if(!(p.length>1&&s+p[1]===r))q=o.length>1&&r+o[1]===s
return q},
ow(a,b){var s,r,q=$.a_(),p=A.bt(a)
q=q.b
if(q.test(p))return!1
p=A.bt(b)
if(!q.test(p))return!1
if(A.ds(a)+2>17)return!1
s=A.af(a)
for(r=0;r<s.length;++r)if(A.m8(B.b.I(B.b.aQ(s,r)," "),b))return!1
return!A.om(s,A.af(b))},
om(a,b){var s,r,q,p,o,n,m,l
for(s=a.length,r=0,q=0;q<a.length;a.length===s||(0,A.z)(a),++q,r=l){p=a[q]
o=p.length>=3
for(;;){n=b.length
if(r<n){if(!(r>=0))return A.a(b,r)
n=b[r]
m=!0
if(n!==p)if(!(o&&B.a.B(n,p)))if(!A.f6(p,n)){if(!(r<b.length))return A.a(b,r)
if(!A.l2(p,b[r])){if(!(r<b.length))return A.a(b,r)
n=A.fb(p,b[r])}else n=m}else n=m
else n=m
else n=m
n=!n}else n=!1
if(!n)break;++r}l=r+1
if(r>=b.length)return!1}return!0},
l0(a,b,c,d){var s,r,q,p=A.af(a),o=A.af(b)
if(o.length===0)return!1
if(A.l_(A.l1(a).length,p,o,d,!1))return!0
if(!c)return!1
s=A.ds(a)
if(A.l_(s,p,o,d,!0))return!0
r=A.fa(p)
q=A.fa(o)
if(r.length===p.length&&q.length===o.length)return!1
return A.l_(s,r,q,d,!0)},
l_(a,b,c,d,e){var s,r
if(A.cg(b,c,1,!1))return!0
if(A.m1(b,c,a,e)||A.on(b,c))return!0
s=A.eL(b)
r=A.eL(c)
if(A.cg(s,r,1,!0))return!0
return d!=null&&A.ol(a,s,r,d)},
ds(a){var s,r,q=A.bt(a),p=A.e("[\u064b-\u0670\u065f\u0640]",!0,!1)
q=A.n(q,p,"")
p=A.e("\\s+",!0,!1)
s=B.a.k(A.n(q,p," ")).length
r=A.l1(a).length
return s>r?s:r},
fa(a){var s,r,q,p,o,n,m,l=A.f([],t.s)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.z)(a),++r){q=a[r]
for(p=q.length,o=0,n=1;n<p;++n){m=q.charCodeAt(n)
if(m>=48&&m<=57){m=q.charCodeAt(n-1)
m=!(m>=48&&m<=57)}else m=!1
if(m){B.b.m(l,B.a.L(q,o,n))
o=n}}B.b.m(l,B.a.H(q,o))}return l},
eL(a){var s,r,q,p,o,n,m=A.f([],t.s)
for(s=0;s<a.length;++s){r=a[s]
q=$.nD().G(r)
if(q==null){B.b.m(m,r)
continue}p=q.b
if(2>=p.length)return A.a(p,2)
o=p[2]
n=o.length===0
if(!n&&!B.w.h(0,o)){B.b.m(m,r)
continue}if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
B.b.m(m,p)
p=!1
if(n){n=s+1
if(n<a.length){p=a[n]
p=p!=="\u062c"&&B.w.h(0,p)}}if(p)++s}return m},
ok(a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=a1.length,a0=a2.length
if(Math.abs(a-a0)>a3)return a3+1
s=a+1
r=J.mj(s,t.bW)
for(q=a0+1,p=t.S,o=0;o<s;++o)r[o]=A.aw(q,0,!1,p)
for(n=0;n<=a;++n){if(!(n<r.length))return A.a(r,n)
B.b.q(r[n],0,n)}for(m=0;m<=a0;++m){if(0>=r.length)return A.a(r,0)
B.b.q(r[0],m,m)}for(n=1;n<=a;++n)for(q=n>1,p=n-1,l=n-2,m=1;m<=a0;++m){k=a1[p]
j=m-1
i=a2[j]
h=k===i?0:1
g=r.length
if(!(p<g))return A.a(r,p)
f=r[p]
e=f.length
if(!(m<e))return A.a(f,m)
d=f[m]+1
if(!(n<g))return A.a(r,n)
c=r[n]
if(!(j<c.length))return A.a(c,j)
b=c[j]+1
if(b<d)d=b
if(!(j<e))return A.a(f,j)
b=f[j]+h
if(b<d)d=b
j=!1
if(q)if(m>1){f=m-2
if(k===a2[f]){if(!(l>=0))return A.a(a1,l)
if(a1[l]===i){if(!(l<g))return A.a(r,l)
k=r[l]
if(!(f<k.length))return A.a(k,f)
f=k[f]+1<d
k=f}else k=j}else k=j}else k=j
else k=j
if(k){if(!(l>=0&&l<g))return A.a(r,l)
k=r[l]
j=m-2
if(!(j>=0&&j<k.length))return A.a(k,j)
d=k[j]+1}B.b.q(c,m,d)}if(!(a<r.length))return A.a(r,a)
a=r[a]
if(!(a0<a.length))return A.a(a,a0)
return a[a0]},
fb(a,b){var s,r,q,p
if(a===b)return!1
s=$.a_().b
if(!s.test(a))s=s.test(b)
else s=!0
if(s)return!1
a=A.m4(a)
b=A.m4(b)
r=a.length
q=b.length
r=r<q?r:q
if(a===b)return r>=5
if(r<5)return!1
p=r>=8?2:1
return A.ok(a,b,p)<=p},
m4(a){return a.length>4&&B.a.B(a,"\u0627\u0644")?B.a.H(a,2):a},
ol(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h
if(c.length===0||b.length<2)return!1
s=B.b.gE(c)
if(s.length>=3){r=$.a_()
r=r.b.test(s)||d.b.h(0,s)}else r=!0
if(r)return!1
r=d.b
q=d.a
p=a>=17
o=1
for(;;){if(!(o<=2&&o<b.length))break
A:{n=B.b.aQ(b,o)
if(B.b.gE(n)!==s)break A
m=!1
l=!0
k=0
for(;;){if(!(k<o&&l))break
B:{if(!(k<b.length))return A.a(b,k)
j=b[k]
i=!1
if(B.b.h(c,j))l=i
else if(r.h(0,j))break B
else{h=k===0
if(h&&q.h(0,j))break B
else if(h&&q.v(0,new A.eM(s,j)))m=!0
else l=i}}++k}if(!l)break A
if(n.length===1){if(p)return!0
break A}if(A.cg(n,c,m?0:1,!0))return!0}++o}return!1},
cg(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e
if(a.length<2||b.length===0)return!1
s=b.length
r=A.aw(s,!1,!1,t.y)
for(q=0,p=0;p<a.length;++p){o=a[p]
n=$.a_()
m=n.b.test(o)
n=b.length
l=-1
k=0
for(;;){if(!(k<n&&l<0))break
if(!(k<s))return A.a(r,k)
if(!r[k]){if(!(k<n))return A.a(b,k)
j=b[k]===o}else j=!1
if(j)l=k;++k}if(l<0&&!m&&p>0&&o.length>=3){k=0
for(;;){n=b.length
if(!(k<n&&l<0))break
if(!(k<s))return A.a(r,k)
j=!1
if(!r[k]){i=$.a_()
if(!(k<n))return A.a(b,k)
n=b[k]
if(!i.b.test(n)){if(!(k<b.length))return A.a(b,k)
n=B.a.B(b[k],o)}else n=j}else n=j
if(n)l=k;++k}}h=!1
if(l<0&&!m){n=p>0
k=0
for(;;){j=b.length
if(!(k<j&&l<0))break
if(!(k<s))return A.a(r,k)
i=!1
if(!r[k]){if(!(k<j))return A.a(b,k)
if(!A.f6(o,b[k])){if(n){if(!(k<b.length))return A.a(b,k)
j=A.l2(o,b[k])}else j=!1
if(!j)if(d){if(!(k<b.length))return A.a(b,k)
j=A.fb(o,b[k])}else j=i
else j=!0}else j=!0}else j=i
if(j){l=k
h=!0}++k}}if(l<0&&!m&&p>0&&o.length>=3)for(n=A.m2(o),j=n.$ti,n=new A.aC(n.a(),j.i("aC<1>")),j=j.c;n.l();){i=n.b
if(i==null)i=j.a(i)
k=0
for(;;){g=b.length
if(!(k<g&&l<0))break
if(!(k<s))return A.a(r,k)
f=!1
if(!r[k]){e=$.a_()
if(!(k<g))return A.a(b,k)
g=b[k]
if(!e.b.test(g)){if(!(k<b.length))return A.a(b,k)
g=B.a.B(b[k],i)}else g=f}else g=f
if(g){l=k
h=!0}++k}if(l>=0)break}if(l<0)return!1
if(h){++q
n=q>c}else n=!1
if(n)return!1
B.b.q(r,l,!0)}return!0},
m1(a,b,c,d){var s,r,q,p,o,n,m,l,k
if(a.length<3)return!1
s=B.b.I(a," ").length
if((d&&c>s?c:s)<17)return!1
r=B.b.gaA(a)
q=r.length
p=!0
if(q!==0)if(q<=2){q=$.a_()
q=q.b.test(r)}else q=p
else q=p
if(q)return!1
o=a.length-1
q=A.lp(a,0,A.bM(o,"count",t.S),A.x(a).c)
n=q.R(0,q.$ti.i("l(w.E)").a(new A.eP())).gn(0)
if(n<2)q=!(d&&n>=1&&o>=3)
else q=!1
if(q)return!1
m=A.aw(b.length,!1,!1,t.y)
for(l=0;l<a.length-1;++l){k=A.dr(b,m,new A.eQ(a,l))
if(k<0)return!1
B.b.q(m,k,!0)}return A.dr(b,m,new A.eR(r))>=0},
on(a,b){var s,r,q,p,o,n,m,l
for(s=t.N,r=0;q=r+1,p=a.length,q<p;r=q){if(!(r<p))return A.a(a,r)
o=a[r]
n=a[q]
if(o.length>2&&n.length>2)continue
p=$.a_().b
if(!p.test(o))p=p.test(n)
else p=!0
if(p)continue
m=o+n
if(m.length<4||!B.b.h(b,m))continue
p=A.o(B.b.aR(a,0,r),s)
p.push(m)
B.b.C(p,B.b.aQ(a,r+2))
l=A.x(p)
if(new A.u(p,l.i("l(1)").a(new A.eN()),l.i("u<1>")).gn(0)<2)continue
if(A.cg(p,b,0,!1))return!0}return!1},
or(a,b){var s,r,q,p,o,n,m,l,k=A.eL(A.af(a)),j=A.eL(A.af(b)),i=new A.f4()
for(s=0;r=s+1,q=j.length,r<q;s=r){if(!(s<q))return A.a(j,s)
q=j[s]
if(q.length>=4){p=$.a_()
q=!p.b.test(q)}else q=!1
if(q){if(!(r<j.length))return A.a(j,r)
q=j[r]
if(q.length>=4){p=$.a_()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=j.length
if(!(s<q))return A.a(j,s)
p=j[s]
if(!(r<q))return A.a(j,r)
o=B.b.br(k,p+j[r])
if(o<0||!i.$2(k,o))continue
if(A.cg(k,A.kZ(j,s),0,!1))return!0}for(n=0;m=n+1,q=k.length,m<q;n=m){if(!(n<q))return A.a(k,n)
q=k[n]
if(q.length>=4){p=$.a_()
q=!p.b.test(q)}else q=!1
if(q){if(!(m<k.length))return A.a(k,m)
q=k[m]
if(q.length>=4){p=$.a_()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=k.length
if(!(n<q))return A.a(k,n)
p=k[n]
if(!(m<q))return A.a(k,m)
if(!B.b.h(j,p+k[m]))continue
l=A.kZ(k,n)
if(!i.$2(l,n))continue
if(A.cg(l,j,0,!1))return!0}return!1},
kZ(a,b){var s,r,q=A.o(B.b.aR(a,0,b),t.N),p=a.length
if(!(b<p))return A.a(a,b)
s=a[b]
r=b+1
if(!(r<p))return A.a(a,r)
q.push(s+a[r])
B.b.C(q,B.b.aQ(a,b+2))
return q},
oq(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.af(a),h=A.af(b)
if(i.length<3||A.ds(a)<17)return!1
s=B.b.gaA(i)
if(s.length===2){r=$.a_()
r=r.b.test(s)}else r=!0
if(r)return!1
q=B.b.aR(i,0,i.length-1)
r=A.x(q)
if(new A.u(q,r.i("l(1)").a(new A.f0()),r.i("u<1>")).gn(0)<2)return!1
r=h.length
p=A.aw(r,!1,!1,t.y)
for(o=-1,n=0;m=q.length,n<m;++n){l=A.dr(h,p,new A.f1(q,n))
if(l>=0)B.b.q(p,l,!0)
else{if(n===0||o>=0)return!1
o=n}}if(o<0)return!1
k=new A.f3()
if(!(o<m))return A.a(q,o)
j=q[o]
if(!k.$1(j))return!1
for(l=0;l<h.length;++l){if(!(l<r))return A.a(p,l)
m=!0
if(!p[l])if(k.$1(h[l])){if(!(l<h.length))return A.a(h,l)
m=!A.l2(j,h[l])}if(m)continue
B.b.q(p,l,!0)
if(A.dr(h,p,new A.f2(s))>=0)return!0
B.b.q(p,l,!1)}return!1},
ox(a,b){var s,r,q,p,o,n,m=A.af(a),l=A.af(b)
if(m.length<4||B.b.gaA(m).length!==2)return!1
for(s=0;r=m.length,s+2<r;s=p){if(!(s<r))return A.a(m,s)
q=m[s]
p=s+1
if(!(p<r))return A.a(m,p)
o=m[p]
if(q.length>2&&o.length>2)continue
r=$.a_().b
if(!r.test(q))r=r.test(o)
else r=!0
if(r)continue
n=q+o
if(n.length<4||!B.b.h(l,n))continue
if(A.m1(A.kZ(m,s),l,0,!1))return!0}return!1},
oo(a,b,c){var s,r,q=new A.eO(c),p=A.e("^(\\d+)(.*)$",!0,!1)
if(!(b>=0&&b<a.length))return A.a(a,b)
s=p.G(a[b])
if(s==null)return null
p=s.b
if(2>=p.length)return A.a(p,2)
r=p[2]
r.toString
if(q.$1(r)){if(1>=p.length)return A.a(p,1)
q=p[1]
q.toString
return new A.aR(q,1)}if(r.length===0){r=b+1
q=r<a.length&&q.$1(a[r])}else q=!1
if(q){if(1>=p.length)return A.a(p,1)
q=p[1]
q.toString
return new A.aR(q,2)}return null},
m3(a,b){var s,r,q,p,o,n=A.f([],t.s)
for(s=0;s<a.length;++s){r=A.oo(a,s,b)
if(r==null){if(!(s>=0&&s<a.length))return A.a(a,s)
B.b.m(n,a[s])
continue}if(s>0){q=$.nC()
p=s-1
if(!(p<a.length))return A.a(a,p)
p=a[p]
o=q.b.test(p)}else o=!1
q=r.a
if(o){if(0>=n.length)return A.a(n,-1)
q=n.pop()+"+"+q+"#"}else q+="#"
B.b.m(n,q)
s+=r.b-1}return n},
ov(a,b){var s,r,q,p,o,n=$.lL(),m=A.bt(a)
if(n.b.test(m))return!1
s=A.m3(A.af(a),!1)
if(!B.b.v(s,new A.f7()))return!1
n=A.x(s)
if(new A.u(s,n.i("l(1)").a(new A.f8()),n.i("u<1>")).gn(0)<2)return!1
r=A.m3(A.af(b),!0)
q=A.aw(r.length,!1,!1,t.y)
for(n=s.length,p=0;p<s.length;s.length===n||(0,A.z)(s),++p){o=A.dr(r,q,new A.f9(s[p]))
if(o<0)return!1
B.b.q(q,o,!0)}return!0},
dr(a,b,c){var s,r
for(s=b.length,r=0;r<a.length;++r){if(!(r<s))return A.a(b,r)
if(!b[r]&&c.$1(a[r]))return r}return-1},
eT(a,b,c,d,e){var s,r,q,p,o,n=new A.f_(b,d),m=n.$1(new A.eU(a,e))
if(J.a0(m)!==0||!c)return m
s=n.$1(new A.eV(a,e))
if(J.a0(s)!==0)return s
r=n.$1(new A.eW(a))
if(J.a0(r)!==0)return r
q=n.$1(new A.eX(a))
p=J.V(q)
if(p.gn(q)!==0)return p.gn(q)===1?q:B.f
o=n.$1(new A.eY(a))
p=J.V(o)
if(p.gn(o)!==0)return p.gn(o)===1?o:B.f
return n.$1(new A.eZ(a))},
m6(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=$.lL(),d=A.bt(a)
if(e.b.test(d))return B.f
s=A.ta(a)
r=A.ma(A.fa(A.af(s)))
q=A.ds(s)
p=A.Y(t.N,t.i)
for(e=b.length,d=c.b,o=1/0,n=0;n<b.length;b.length===e||(0,A.z)(b),++n){m=b[n]
l=B.a.k(m.a)
if(l.length===0)continue
k=A.ry(r,A.ma(A.fa(A.af(l))),d,q)
if(k==null)continue
j=B.a.k(m.b)
i=j.length!==0?j:"name:"+l
h=p.j(0,i)
if(h==null||k<h)p.q(0,i,k)
if(k<o)o=k}e=A.f([],t.s)
for(d=new A.a8(p,p.$ti.i("a8<1,2>")).gu(0),g=o+1;d.l();){f=d.d
if(f.b<=g)e.push(f.a)}B.b.ak(e)
return e},
m5(a,b){var s,r,q,p=null,o=a.length
if(o===0||o>30)return p
for(s=p,r=0;r<a.length;a.length===o||(0,A.z)(a),++r){q=b.$1(a[r])
if(q.gJ(q))return p
if(s==null)s=q
else if(s.gn(s)!==q.gn(q)||!s.d7(q))return p}return B.b.gE(a)},
b0:function b0(a,b){this.a=a
this.b=b},
bV:function bV(a,b){this.a=a
this.b=b},
eS:function eS(){},
f5:function f5(a){this.a=a},
eM:function eM(a,b){this.a=a
this.b=b},
eP:function eP(){},
eQ:function eQ(a,b){this.a=a
this.b=b},
eR:function eR(a){this.a=a},
eN:function eN(){},
f4:function f4(){},
f0:function f0(){},
f1:function f1(a,b){this.a=a
this.b=b},
f3:function f3(){},
f2:function f2(a){this.a=a},
eO:function eO(a){this.a=a},
f7:function f7(){},
f8:function f8(){},
f9:function f9(a){this.a=a},
f_:function f_(a,b){this.a=a
this.b=b},
eU:function eU(a,b){this.a=a
this.b=b},
eV:function eV(a,b){this.a=a
this.b=b},
eW:function eW(a){this.a=a},
eX:function eX(a){this.a=a},
eY:function eY(a){this.a=a},
eZ:function eZ(a){this.a=a},
ma(a){var s,r,q,p,o,n,m,l,k,j,i=A.f([],t.s)
for(s=!1,r=0;r<a.length;++r){q=$.nX().G(a[r])
s=!1
if(q==null){if(!(r<a.length))return A.a(a,r)
B.b.m(i,a[r])
continue}p=!1
if(r>0){o=r-1
if(!(o<a.length))return A.a(a,o)
o=a[o]
n=o.length
if(n!==0){if(0>=n)return A.a(o,0)
p=o.charCodeAt(0)>=48&&o.charCodeAt(0)<=57}}if(!p){m=!1
if(r>1){p=r-1
if(!(p<a.length))return A.a(a,p)
if(B.o.h(0,a[p])){p=r-2
if(!(p<a.length))return A.a(a,p)
p=a[p]
o=p.length
if(o!==0){if(0>=o)return A.a(p,0)
p=p.charCodeAt(0)>=48&&p.charCodeAt(0)<=57}else p=m}else p=m
m=p}}else m=!0
p=q.b
if(2>=p.length)return A.a(p,2)
l=p[2]
k=l.length===0
if(k&&r+1<a.length){o=r+1
if(!(o<a.length))return A.a(a,o)
j=a[o]
if(B.x.h(0,j)||B.o.h(0,j)){l=j
r=o}else s=k}else s=k
if(B.o.h(0,l)){o=m?"+":""
if(1>=p.length)return A.a(p,1)
B.b.m(i,o+A.j(p[1])+"#")}else{if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
B.b.m(i,p)
if(l.length!==0&&!B.x.h(0,l))B.b.m(i,l)}}return new A.fc(i,s)},
db(a){var s,r,q
for(s=new A.bu(a),r=t.I,s=new A.am(s,s.gn(0),r.i("am<A.E>")),r=r.i("A.E");s.l();){q=s.d
if(q==null)q=r.a(q)
if(q>=48&&q<=57)return!0}return!1},
qy(a,b){var s,r
if(a===b)return 0
s=$.cf()
if(s.h(0,a)&&s.h(0,b))return 0.5
s=$.nZ()
r=s.j(0,a)
return r!=null&&r===s.j(0,b)?0.5:1},
df(a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=a6.length,a5=a7.length
if(a4-a5<=4)s=!a8&&a5-a4>4
else s=!0
if(s)return 99
s=a5+1
r=t.i
q=A.aw(s,0,!1,r)
p=A.aw(s,0,!1,r)
o=A.aw(s,0,!1,r)
for(n=1;n<=a5;++n){s=n-1
r=p[s]
B.b.q(p,n,r+($.cf().h(0,a7.charCodeAt(s))?0.5:1))}for(m=1;m<=a4;++m,l=o,o=q,q=p,p=l){k=a6.charCodeAt(m-1)
s=p.length
if(0>=s)return A.a(p,0)
r=p[0]
j=$.cf()
B.b.q(o,0,r+(j.h(0,k)?0.5:1))
r=o.length
if(0>=r)return A.a(o,0)
i=o[0]
for(h=m>1,g=m-2,f=q.length,n=1;n<=a5;++n){e=n-1
d=a7.charCodeAt(e)
if(!(e<s))return A.a(p,e)
c=p[e]+A.qy(k,d)
if(!(n<s))return A.a(p,n)
b=p[n]
a=b+(j.h(0,k)?0.5:1)
if(!(e<r))return A.a(o,e)
e=o[e]
a0=e+(j.h(0,d)?0.5:1)
if(a<c)c=a
if(a0<c)c=a0
e=!1
if(h)if(n>1)if(k===a7.charCodeAt(n-2)){if(!(g>=0))return A.a(a6,g)
e=a6.charCodeAt(g)===d}if(e){e=n-2
if(!(e>=0&&e<f))return A.a(q,e)
a1=q[e]+0.75
if(a1<c)c=a1}B.b.q(o,n,c)
if(c<i)i=c}if(i>3)return 99}if(!a8){if(!(a5<p.length))return A.a(p,a5)
return p[a5]}for(s=p.length,a2=99,n=2;n<=a5;++n){if(!(n<s))return A.a(p,n)
a3=p[n]
if(a3<a2)a2=a3}return a2},
n7(a){var s=t.I
return A.pY(new A.u(new A.bu(a),s.i("l(A.E)").a(new A.km()),s.i("u<A.E>")))},
ta(a){var s=$.o_(),r=t.gQ.a(new A.kQ())
A.pF(0,0,a.length,"startIndex")
return A.t7(a,s,r,0)},
na(a){var s,r,q,p,o
if(a.length<3)return null
for(s=0;s<3;++s){if(!(s<a.length))return A.a(a,s)
r=a[s]
if(r.length>3||A.db(r))return null}r=a.length
if(0>=r)return A.a(a,0)
q=a[0]
if(1>=r)return A.a(a,1)
p=a[1]
if(2>=r)return A.a(a,2)
o=q+p+a[2]
return o.length>=6?o:null},
ry(a,b,c,d){var s,r,q,p={},o=a.a,n=b.a
if(o.length<2||n.length===0||A.db(B.b.gE(o)))return null
s=c.h(0,B.b.gE(n))
r=s?2:1
q=A.aw(n.length,!1,!1,t.y)
p.a=null
new A.kv(p,o,r,q,n,a,d,s,c,new A.ku(q)).$5(0,0,0,0,!0)
return p.a},
fc:function fc(a,b){this.a=a
this.b=b},
km:function km(){},
kQ:function kQ(){},
ku:function ku(a){this.a=a},
kv:function kv(a,b,c,d,e,f,g,h,i,j){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j},
kw:function kw(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
pG(a){var s,r,q,p=a.as,o=a.Q
if(p.length!==o.length||B.b.v(p,new A.j3()))return null
s=A.f([],t.cg)
for(r=0;r<p.length;++r){q=B.a.k(p[r])
if(!(r<o.length))return A.a(o,r)
s.push(new A.cW(B.a.k(o[r]),q))}return s},
mE(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=t.N,c=A.bx(a0,d),b=A.H(d),a=A.H(d)
for(s=a1.length,r=t.s,q=0;q<a1.length;a1.length===s||(0,A.z)(a1),++q){p=a1[q]
o=A.f([],r)
n=p.dy
m=n!=null
n=m?n.r:p.as
l=n.length
k=0
for(;k<n.length;n.length===l||(0,A.z)(n),++k){j=B.a.k(n[k])
if(j.length!==0)o.push(j)}c.C(0,o)
n=A.f([],r)
for(l=p.y,j=l.length,k=0;k<l.length;l.length===j||(0,A.z)(l),++k){i=B.a.k(l[k])
if(i.length!==0)n.push(i)}c.C(0,n)
b.C(0,n)
h=m?null:A.pG(p)
if(h==null||B.b.v(h,new A.j2())){b.C(0,o)
continue}g=A.H(d)
for(o=h.length,k=0;k<h.length;h.length===o||(0,A.z)(h),++k){f=h[k]
n=$.nK()
m=f.b
if(n.b.test(m)&&g.m(0,f.a))b.m(0,m)
else a.m(0,m)}}a.dG(b)
d=A.f([],r)
for(s=A.r(c),r=A.bb(c,c.r,s.c),o=r.$ti.c;r.l();){n=r.d
if(n==null)n=o.a(n)
if(!a.h(0,B.a.k(n)))d.push(n)}e=A.o(c,s.c)
return new A.j1(e,d.length===0?e:d)},
j1:function j1(a,b){this.a=a
this.b=b},
j3:function j3(){},
j2:function j2(){},
kY(a){if($.kX.a>5000)$.kX.av(0)
return $.kX.aJ(a,new A.eE(a))},
og(a){var s,r,q,p,o,n,m=A.e("[\\u064B-\\u065F\\u0670\\u0640]",!0,!1)
m=A.n(a.toLowerCase(),m,"")
s=A.e("[\u0623\u0625\u0622]",!0,!1)
m=A.n(m,s,"\u0627")
m=A.n(m,"\u0629","\u0647")
m=A.n(m,"\u0649","\u064a")
m=A.n(m,"\u0624","\u0648")
r=A.n(m,"\u0626","\u064a")
m=A.e("\\s*\\([^)]*\\)|\\s*\\[[^\\]]*\\]",!0,!1)
r=A.n(r,m," ")
for(q=0;q<11;++q){p=B.ab[q]
r=A.n(r,p," ")}m=A.e("[^\\w\\s\\d\\u0600-\\u06FF]",!0,!1)
m=B.a.a3(A.n(r,m," "),A.e("\\s+",!0,!1))
s=A.x(m)
o=s.i("u<1>")
n=A.o(new A.u(m,s.i("l(1)").a(new A.eD()),o),o.i("d.E"))
return B.a.k(B.b.I(n," "))},
eE:function eE(a){this.a=a},
eD:function eD(){},
m0(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.kY(a)
if(g.length===0||b.length===0)return null
s=A.Y(t.S,t.N)
for(r=0;r<b.length;++r){q=A.kY(b[r])
if(q.length!==0)s.q(0,r,q)}if(s.a===0)return null
p=s.$ti
o=p.i("a8<1,2>")
n=o.i("l(d.E)")
m=o.i("u<d.E>")
l=m.i("d.E")
k=A.o(new A.u(new A.a8(s,o),n.a(new A.eG(g)),m),l)
j=k.length
if(j===1){p=B.b.gE(k).a
if(!(p>=0&&p<b.length))return A.a(b,p)
return b[p]}if(j>1)return null
i=A.o(new A.u(new A.a8(s,o),n.a(new A.eH(g)),m),l)
if(i.length!==0){B.b.a2(i,new A.eI())
o=A.x(i)
n=o.i("u<1>")
h=A.o(new A.u(i,o.i("l(1)").a(new A.eJ(B.b.gE(i).b.length)),n),n.i("d.E"))
if(h.length===1)if(!new A.al(s,p.i("al<2>")).v(0,new A.eK(B.b.gE(h).b,g))){p=B.b.gE(h).a
if(!(p>=0&&p<b.length))return A.a(b,p)
return b[p]}}return A.oj(g,s,b)},
oi(a,b){if(!B.a.B(b,a)||b.length<=a.length)return!1
return B.a.B(B.a.H(b,a.length)," ")},
oj(a,b,c){var s,r,q,p,o,n,m=A.H(t.S)
for(s=A.r(b).i("b4<1,2>"),r=0;r<14;++r){q=B.aj[r]
if(!A.P(a,q,0))continue
for(p=new A.b4(b,b.r,b.e,s);p.l();){o=p.d
n=o.b
if(A.P(n,q,0))m.m(0,o.a)}}if(m.a!==1)return null
s=m.gE(0)
if(!(s>=0&&s<c.length))return A.a(c,s)
return c[s]},
eG:function eG(a){this.a=a},
eH:function eH(a){this.a=a},
eI:function eI(){},
eJ:function eJ(a){this.a=a},
eK:function eK(a,b){this.a=a
this.b=b},
rW(c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1=864e8,c2=c6==null?c0:A.dj(c6),c3=c5==null?c0:A.dj(c5)
try{s=A.e("(\\d{4})\\s*[/\\-.]\\s*(\\d{1,2})\\s*[/\\-.]\\s*(\\d{1,2})(?!\\d)",!0,!1).G(c4)
r=s==null?A.e("(?<!\\d)(\\d{1,2})\\s*[/\\-.]\\s*(\\d{1,2})\\s*[/\\-.]\\s*(\\d{2,4})(?!\\d)",!0,!1).G(c4):c0
if(s!=null){b5=s.b
if(1>=b5.length)return A.a(b5,1)
b5=b5[1]
b6=s.b
if(2>=b6.length)return A.a(b6,2)
b6=b6[2]
b7=s.b
if(3>=b7.length)return A.a(b7,3)
b8=A.j(b5)+"/"+A.j(b6)+"/"+A.j(b7[3])}else if(r!=null){b5=r.b
if(1>=b5.length)return A.a(b5,1)
b5=b5[1]
b6=r.b
if(2>=b6.length)return A.a(b6,2)
b6=b6[2]
b7=r.b
if(3>=b7.length)return A.a(b7,3)
b7=A.j(b5)+"/"+A.j(b6)+"/"+A.j(b7[3])
b8=b7}else{b5=A.e("[^\\d/\\-]",!0,!1)
b5=A.n(c4,b5,"")
b8=b5}q=b8
if(J.lO(q,"/")){p=J.lQ(q,"/")
if(J.a0(p)>=3){o=A.bq(J.bf(p,0))
n=A.bq(J.bf(p,1))
m=A.bq(J.bf(p,2))
b5=m
if(typeof b5!=="number")return b5.b9()
if(b5<100){b5=m
if(typeof b5!=="number")return b5.aM()
m=b5+2000}l=new A.kM(c2,c3)
b5=o
if(typeof b5!=="number")return b5.ad()
if(b5>1000){b5=l.$3(o,n,A.bq(J.bf(p,2)))
return b5}b5=o
if(typeof b5!=="number")return b5.ad()
if(b5>12){b5=n
if(typeof b5!=="number")return b5.aN()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,n,o)
return b5}b5=n
if(typeof b5!=="number")return b5.ad()
if(b5>12){b5=o
if(typeof b5!=="number")return b5.aN()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,o,n)
return b5}k=l.$3(m,n,o)
j=l.$3(m,o,n)
i=new A.ac(Date.now(),0,!1)
h=i.ae(c1)
g=k.Y(h)
f=j.Y(h)
if(g&&!f)return j
if(f&&!g)return k
if(c2!=null||c3!=null){e=c2!=null?A.a7(A.a9(c2),A.ay(c2),A.ax(c2)):A.a7(2000,1,1)
d=c3!=null?A.a7(A.a9(c3),A.ay(c3),A.ax(c3)):A.a7(2100,1,1)
c=!k.a5(e)&&!k.Y(d)
b=!j.a5(e)&&!j.Y(d)
if(b&&!c)return j
if(c&&!b)return k}a=Math.abs(B.d.a_(i.cg(k).a,c1))
a0=Math.abs(B.d.a_(i.cg(j).a,c1))
b5=a0
b6=a
if(typeof b5!=="number")return b5.b9()
if(typeof b6!=="number")return A.rM(b6)
if(b5<b6){b5=a0
if(typeof b5!=="number")return b5.aN()
b5=b5<=60}else b5=!1
if(b5)return j
return k}}else if(J.lO(q,"-")){a1=J.lQ(q,"-")
if(J.a0(a1)>=3){a2=A.bq(J.bf(a1,0))
a3=A.bq(J.bf(a1,1))
a4=A.bq(J.bf(a1,2))
a5=new A.kN(c2,c3)
b5=a2
if(typeof b5!=="number")return b5.ad()
if(b5>1000){b5=a5.$3(a2,a3,a4)
return b5}else{b5=a4
if(typeof b5!=="number")return b5.b9()
if(b5<100){b5=a4
if(typeof b5!=="number")return b5.aM()
m=b5+2000}else m=a4
a6=m
b5=a2
if(typeof b5!=="number")return b5.ad()
if(b5>12){b5=a3
if(typeof b5!=="number")return b5.aN()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a3,a2)
return b5}b5=a3
if(typeof b5!=="number")return b5.ad()
if(b5>12){b5=a2
if(typeof b5!=="number")return b5.aN()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a2,a3)
return b5}a7=a5.$3(a6,a3,a2)
a8=a5.$3(a6,a2,a3)
a9=new A.ac(Date.now(),0,!1)
b0=a9.ae(c1)
if(a7.Y(b0)&&!a8.Y(b0))return a8
if(a8.Y(b0)&&!a7.Y(b0))return a7
if(c2!=null||c3!=null){b1=c2!=null?A.a7(A.a9(c2),A.ay(c2),A.ax(c2)):A.a7(2000,1,1)
b2=c3!=null?A.a7(A.a9(c3),A.ay(c3),A.ax(c3)):A.a7(2100,1,1)
b3=!a7.a5(b1)&&!a7.Y(b2)
b4=!a8.a5(b1)&&!a8.Y(b2)
if(b4&&!b3)return a8
if(b3&&!b4)return a7}return a7}}}}catch(b9){}return c0},
kM:function kM(a,b){this.a=a
this.b=b},
kN:function kN(a,b){this.a=a
this.b=b},
rY(a){var s,r,q,p,o,n=$.o0(),m=n.G(B.a.k(A.b_(A.j(a==null?"":a),!0)).toLowerCase())
if(m==null)return""
n=m.b
if(1>=n.length)return A.a(n,1)
s=n[1]
s.toString
r=A.bq(s)
if(2>=n.length)return A.a(n,2)
s=n[2]
s.toString
q=A.bq(s)
if(3>=n.length)return A.a(n,3)
p=n[3]
if(q>59||r>23)return""
if(p!=null&&r<=12){o=B.a.B(p,"p")||p==="\u0645"
if(r===0)return""
n=B.d.aj(r,12)
r=n+(o?12:0)}n=new A.kO()
return A.j(n.$1(r))+":"+A.j(n.$1(q))},
kO:function kO(){},
lo(a){var s=B.a.a3(B.a.k(A.b_(a,!0)),A.e("[\\/\\-\\\\\\s]+",!0,!1)),r=A.x(s),q=r.i("u<1>")
s=A.o(new A.u(s,r.i("l(1)").a(new A.jL()),q),q.i("d.E"))
return s},
mJ(a){return a.length!==0&&a!=="0"&&a.toUpperCase()!=="DEF"},
pW(a){var s,r=A.e("(\\d+)$",!0,!1).G(A.b_(B.a.k(a),!0))
if(r==null)s=""
else{s=r.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString}return s},
mK(a){var s,r=A.f([],t.s),q=new A.jJ(r)
q.$1(a.F("branchCode"))
s=a.gbv()
s=s==null?null:s.F("storeId")
q.$1(s==null?"":s)
return r},
pT(a,b){var s,r,q,p,o,n=a.gbv()
n=n==null?null:n.F("receiptPattern")
s=B.a.k(n==null?"":n)
if(s.length===0)return null
n=A.lo(s)
r=A.x(n)
q=r.i("C<1,c>")
p=A.o(new A.C(n,r.i("c(1)").a(new A.jI()),q),q.i("w.E"))
o=B.b.b1(p,b.toUpperCase())
if(o<0)return null
return p.length-1-o},
pU(a,b,c){var s,r,q,p,o,n,m,l,k,j=A.lo(a),i=A.x(j),h=i.i("C<1,c>"),g=A.o(new A.C(j,i.i("c(1)").a(new A.jK()),h),h.i("w.E"))
if(g.length<2)return null
s=A.Y(t.N,c)
for(j=b.length,r=0;r<b.length;b.length===j||(0,A.z)(b),++r){q=b[r]
for(i=A.mK(q),h=i.length,p=0;p<i.length;i.length===h||(0,A.z)(i),++p){o=i[p]
n=A.pT(q,o)
if(n==null){m=B.b.gaA(g)
l=A.e("^\\d{6,8}$",!0,!1)
if(!l.b.test(m))continue
n=1}m=g.length
k=m-1-n
if(k<0||k>=m)continue
if(!(k>=0&&k<m))return A.a(g,k)
if(g[k]===o){i=q.a.j(0,"id")
s.q(0,B.a.k(A.j(i==null?"":i)),q)
break}}}return s.a===1?new A.al(s,s.$ti.i("al<2>")).gE(0):null},
mL(a){var s,r,q,p=A.lo(a)
if(p.length>=3){s=B.b.gaA(p)
r=A.e("^\\d{6,8}$",!0,!1)
s=!r.b.test(s)}else s=!0
if(s)return""
s=p.length
r=s-2
if(!(r>=0))return A.a(p,r)
q=p[r]
s=A.e("^\\d{1,6}$",!0,!1)
return s.b.test(q)?q:""},
mH(a,b){var s,r,q,p,o,n,m
if(a.length===0)return null
s=A.f([],t.Y)
for(r="_"+a,q=0;q<b.length;++q){p=B.a.k(b[q])
o=A.P(p,"_",0)?B.a.H(p,B.a.b1(p,"_")+1):p
n=!0
if(p!==a)if(!B.a.aa(p,r)){m=A.e("(\\d+)$",!0,!1).G(A.b_(B.a.k(o),!0))
if(m==null)n=""
else{n=m.b
if(1>=n.length)return A.a(n,1)
n=n[1]
n.toString}n=n===a}if(n)B.b.m(s,q)}return s.length===1?B.b.gE(s):null},
mM(a){var s=A.e("^\\D*0*([1-9]\\d{2,5})$",!0,!1).G(B.a.k(A.b_(a,!0)))
if(s==null)s=null
else{s=s.b
if(1>=s.length)return A.a(s,1)
s=s[1]}return s==null?"":s},
pV(a,b,c){var s,r,q,p,o,n=A.mM(a)
if(n.length===0)return null
s=A.Y(t.N,c)
for(r=b.length,q=0;q<b.length;b.length===r||(0,A.z)(b),++q){p=b[q]
if(B.b.h(A.mK(p),n)){o=p.a.j(0,"id")
s.q(0,B.a.k(A.j(o==null?"":o)),p)}}return s.a===1?new A.al(s,s.$ti.i("al<2>")).gE(0):null},
mI(a,b){var s
if(a==null||a>=b.length)return null
if(a>>>0!==a||a>=b.length)return A.a(b,a)
s=B.a.k(b[a])
return s.length===0?null:s},
jL:function jL(){},
jJ:function jJ(a){this.a=a},
jI:function jI(){},
jK:function jK(){},
pa(a,b){var s,r,q,p,o,n=null,m=a.j(0,"productSetVersion"),l=m==null?n:B.a.k(J.p(m))
if(l==null)l=""
if(l.length===0)return n
m=new A.fG()
s=A.J(a.j(0,"productSetCount"))
if(s!=null)B.c.D(s)
s=A.J(a.j(0,"productSetBarcodeCount"))
s=s==null?n:B.c.D(s)
if(s==null)s=0
r=A.J(a.j(0,"productSetNameCount"))
r=r==null?n:B.c.D(r)
if(r==null)r=0
q=a.j(0,"productSetHash")
q=q==null?n:J.p(q)
if(q==null)q=""
p=m.$1(a.j(0,"productSetCoveredBrandTokens"))
o=m.$1(a.j(0,"productSetBrandHints"))
J.M(a.j(0,"productSetMentionsRollOn"),!0)
return new A.fF(l,s,r,q,p,o,m.$1(a.j(0,"productSetBrandsInNames")),b)},
ld(a){var s
if(t.j.b(a)){s=J.a6(a,new A.fA(),t.N)
s=s.R(0,s.$ti.i("l(w.E)").a(new A.fB()))
s=A.o(s,s.$ti.i("d.E"))}else s=B.f
return s},
p6(a){var s
if(!t.f.b(a))return null
s=a.j(0,"type")
s=s==null?null:J.p(s)
if(s==null)s=""
return new A.fz(s,A.ld(a.j(0,"excludeRuleIds")),A.ld(a.j(0,"brandWords")))},
oh(a){if(!t.f.b(a))return null
return new A.eF(A.ld(a.j(0,"brandWords")))},
pc(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){return new A.U(f,a2,a6,m,c,n,l,d,k,q,a4,a3,a5,a0,a1,r,a,g,h,i,e,s,p,j,o,b)},
mv(b3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5="linkedGifts",a6=null,a7="rewardAmount",a8="rewardType",a9="rewardOptions",b0="matchBrandWords",b1=A.f([],t.ce),b2=t.j
if(b2.b(b3.j(0,a5))){s=J.a6(b2.a(b3.j(0,a5)),new A.fM(),t.G)
s=s.R(0,s.$ti.i("l(w.E)").a(new A.fN()))
b1=A.o(s,s.$ti.i("d.E"))}s=b3.j(0,"linkedGiftId")
r=s==null?a6:J.p(s)
s=b3.j(0,"linkedGiftName")
q=s==null?a6:J.p(s)
if(b1.length===0&&r!=null&&r.length!==0){s=q==null?"":q
p=A.J(b3.j(0,a7))
if(p==null)p=a6
if(p==null)p=0
o=b3.j(0,a8)
o=o==null?a6:J.p(o)
B.b.m(b1,new A.S(r,s,1,p,o==null?"product":o,a6))}s=t.R
p=s.a(b3.j(0,"requiredBrands"))
if(p==null)n=a6
else{p=J.a6(p,new A.fO(),t.N)
p=p.R(0,p.$ti.i("l(w.E)").a(new A.fQ()))
p=A.o(p,p.$ti.i("d.E"))
n=p}if(n==null)n=A.f([],t.s)
p=s.a(b3.j(0,"selectedProductIds"))
if(p==null)m=a6
else{p=J.a6(p,new A.fR(),t.N)
p=p.R(0,p.$ti.i("l(w.E)").a(new A.fS()))
p=A.o(p,p.$ti.i("d.E"))
m=p}if(m==null)m=A.f([],t.s)
p=s.a(b3.j(0,"selectedBarcodes"))
if(p==null)l=a6
else{p=J.a6(p,new A.fT(),t.N)
p=p.R(0,p.$ti.i("l(w.E)").a(new A.fU()))
p=A.o(p,p.$ti.i("d.E"))
l=p}if(l==null)l=A.f([],t.s)
s=s.a(b3.j(0,"selectedProductNames"))
if(s==null)k=a6
else{s=J.a6(s,new A.fV(),t.N)
s=s.R(0,s.$ti.i("l(w.E)").a(new A.fW()))
s=A.o(s,s.$ti.i("d.E"))
k=s}if(k==null)k=A.f([],t.s)
s=b3.j(0,"conditionType")
j=s==null?a6:J.p(s)
if(j==null)j="by_quantity"
s=A.J(b3.j(0,"minSpend"))
i=s==null?a6:s
if(i==null)i=0
s=j==="by_quantity"
h=s?0:i
if(s)g=a6
else{p=A.J(b3.j(0,"maxSpend"))
g=p==null?a6:p}if(s)f=0
else{s=A.J(b3.j(0,"discountTolerance"))
if(s==null)s=a6
f=s==null?0:s}if(b2.b(b3.j(0,a9))){b2=J.oc(b2.a(b3.j(0,a9)),t.f)
s=b2.$ti
s=A.lb(b2,s.i("aW(d.E)").a(new A.fX()),s.i("d.E"),t.J)
b2=A.r(s)
p=b2.i("u<d.E>")
e=A.o(new A.u(s,b2.i("l(d.E)").a(new A.fP()),p),p.i("d.E"))}else e=A.f([],t.dM)
b2=b3.j(0,"id")
b2=b2==null?a6:J.p(b2)
if(b2==null)b2=""
s=b3.j(0,"ruleTitle")
s=s==null?a6:J.p(s)
if(s==null)s=""
p=b3.j(0,"triggerProduct")
p=p==null?a6:J.p(p)
if(p==null)p=""
o=A.J(b3.j(0,"minQuantity"))
o=o==null?a6:B.c.D(o)
if(o==null)o=1
d=b3.j(0,"matchMode")
d=d==null?a6:J.p(d)
if(d==null)d="OR"
c=b3.j(0,a8)
c=c==null?a6:J.p(c)
if(c==null)c="free_product"
b=b3.j(0,"rewardValue")
b=b==null?a6:J.p(b)
if(b==null)b=""
a=A.J(b3.j(0,a7))
if(a==null)a=a6
if(a==null)a=0
a0=J.M(b3.j(0,"allowMultipliers"),!1)
a1=b3.j(0,"gameType")
a1=a1==null?a6:J.p(a1)
a2=A.pa(b3,"")
a3=A.ko(b3.j(0,b0))?A.eq(b3.j(0,b0)):a6
a4=A.p6(b3.j(0,"productScope"))
return A.pc(!a0,A.oh(b3.j(0,"brandFallback")),j,f,a1,b2,r,q,b1,a3,d,g,o,h,a4,a2,n,a,e,c,b,s,l,m,k,p)},
et(a){if((a==null?null:B.a.k(J.p(a)).toLowerCase())==="consuming")return"consuming"
return"exclusive"},
S:function S(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
aW:function aW(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
fF:function fF(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.c=b
_.d=c
_.e=d
_.f=e
_.r=f
_.x=g
_.y=h},
fG:function fG(){},
fH:function fH(){},
fI:function fI(){},
fz:function fz(a,b,c){this.a=a
this.b=b
this.c=c},
fA:function fA(){},
fB:function fB(){},
eF:function eF(a){this.a=a},
U:function U(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=n
_.ax=o
_.ay=p
_.ch=q
_.CW=r
_.cx=s
_.cy=a0
_.db=a1
_.dx=a2
_.dy=a3
_.fr=a4
_.fx=a5
_.fy=a6},
fY:function fY(){},
fZ:function fZ(){},
h_:function h_(){},
h0:function h0(){},
fM:function fM(){},
fN:function fN(){},
fO:function fO(){},
fQ:function fQ(){},
fR:function fR(){},
fS:function fS(){},
fT:function fT(){},
fU:function fU(){},
fV:function fV(){},
fW:function fW(){},
fX:function fX(){},
fP:function fP(){},
rU(){v.G.globalThis.tashilScan={judgeReceipt:A.ly(new A.kI()),buildInstructions:A.ly(new A.kJ()),judgeReading:A.ly(new A.kK())}},
kI:function kI(){},
kH:function kH(){},
kJ:function kJ(){},
kK:function kK(){},
kG:function kG(){},
qW(a){return A.ag(t.f.a(a),t.N,t.z)},
c9(a){t.R.a(a)
return a==null?B.ae:a},
bo(a){var s,r=A.f([],t.s)
for(s=J.E(A.c9(a));s.l();)r.push(A.j(s.gp()))
return r},
kC(a){var s=0,r=A.de(t.N),q,p,o,n,m,l,k,j,i
var $async$kC=A.dg(function(b,c){if(b===1)return A.d8(c,r)
for(;;)switch(s){case 0:n=t.f
m=t.N
l=t.z
k=A.ag(n.a(B.h.aG(a,null)),m,l)
j=new A.ea(A.ag(n.a(k.j(0,"campaign")),m,l))
if(A.cA(j.gby())){q=B.h.a9(A.bi(["error","product_set_unavailable"],m,m),null)
s=1
break}n=A.f([],t.d)
for(m=J.a6(A.c9(k.j(0,"catalog")),A.ny(),t.b),l=m.$ti,m=new A.am(m,m.gn(0),l.i("am<w.E>")),l=l.i("w.E");m.l();){p=m.d
if(p==null)p=l.a(p)
o=p.j(0,"name")
o=A.j(o==null?"":o)
p=p.j(0,"barcode")
n.push(new A.b0(o,A.j(p==null?"":p)))}i=B.h
s=3
return A.c8(A.pb(new A.kD(k,j,n),t.A),$async$kC)
case 3:q=i.a9(c.aL(),null)
s=1
break
case 1:return A.d9(q,r)}})
return A.da($async$kC,r)},
kE(a){var s=0,r=A.de(t.N),q,p,o,n,m,l,k,j,i,h,g,f
var $async$kE=A.dg(function(b,c){if(b===1)return A.d8(c,r)
for(;;)switch(s){case 0:j=t.f
i=t.N
h=t.z
g=A.ag(j.a(B.h.aG(a,null)),i,h)
f=A.f([],t.n)
for(p=J.E(A.c9(g.j(0,"rules")));p.l();)f.push(A.mv(A.ag(j.a(p.gp()),i,h)))
if(A.cA(f)){q=B.h.a9(A.bi(["error","product_set_unavailable"],i,i),null)
s=1
break}p=A.f([],t.c)
for(o=J.E(A.c9(g.j(0,"lines")));o.l();)p.push(A.mh(A.ag(j.a(o.gp()),i,h),null,null))
j=A.f([],t.d)
for(h=J.a6(A.c9(g.j(0,"catalog")),A.ny(),t.b),o=h.$ti,h=new A.am(h,h.gn(0),o.i("am<w.E>")),o=o.i("w.E");h.l();){n=h.d
if(n==null)n=o.a(n)
m=n.j(0,"name")
m=A.j(m==null?"":m)
n=n.j(0,"barcode")
j.push(new A.b0(m,A.j(n==null?"":n)))}s=j.length!==0?3:5
break
case 3:s=6
return A.c8(A.dX(j,p,f,null),$async$kE)
case 6:s=4
break
case 5:c=p
case 4:l=c
k=A.lj(J.M(g.j(0,"allowMultipleChances"),!0),!1,l,null,f,null,A.et(g.j(0,"spendLadderMode")))
j=J.V(k)
h=j.gS(k)
f=j.V(k,0,new A.kF(),t.S)
p=A.lk(k)
o=A.f([],t.ez)
for(j=j.gu(k),n=t.K;j.l();){m=j.gp()
o.push(A.bi(["id",m.a.a,"times",m.b],i,n))}j=A.f([],t.c7)
for(m=J.E(l);m.l();)j.push(m.gp().aL())
q=B.h.a9(A.bi(["eligible",h,"units",f,"value",p,"rules",o,"lines",j],i,n),null)
s=1
break
case 1:return A.d9(q,r)}})
return A.da($async$kE,r)},
bH:function bH(a){this.a=a},
ea:function ea(a){this.a=a
this.c=this.b=$},
kD:function kD(a,b,c){this.a=a
this.b=b
this.c=c},
kF:function kF(){},
rX(a){if(typeof dartPrint=="function"){dartPrint(a)
return}if(typeof console=="object"&&typeof console.log!="undefined"){console.log(a)
return}if(typeof print=="function"){print(a)
return}throw"Unable to print message: "+String(a)},
ly(a){var s
if(typeof a=="function")throw A.i(A.bT("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d){return b(c,d,arguments.length)}}(A.qw,a)
s[$.kR()]=a
return s},
qw(a,b,c){t.Z.a(a)
if(A.aj(c)>=1)return a.$1(b)
return a.$0()},
qx(a,b,c,d){t.Z.a(a)
A.aj(d)
if(d>=2)return a.$2(b,c)
if(d===1)return a.$1(b)
return a.$0()},
rw(a,b,c){var s,r
if(b==null)return c.a(new a())
if(b instanceof Array)switch(b.length){case 0:return c.a(new a())
case 1:return c.a(new a(b[0]))
case 2:return c.a(new a(b[0],b[1]))
case 3:return c.a(new a(b[0],b[1],b[2]))
case 4:return c.a(new a(b[0],b[1],b[2],b[3]))}s=[null]
B.b.C(s,b)
r=a.bind.apply(a,s)
String(r)
return c.a(new r())},
lE(a,b){return A.rD(a,t.dW.a(b))},
rD(a,b){var s=0,r=A.de(t.ax),q
var $async$lE=A.dg(function(c,d){if(c===1)return A.d8(d,r)
for(;;)switch(s){case 0:q=A.aZ(B.n)
s=1
break
case 1:return A.d9(q,r)}})
return A.da($async$lE,r)},
b_(a,b){var s,r,q,p
for(s=a,r=0;r<10;++r){q=B.a4[r]
p=B.t[r]
s=A.n(s,q,p)
q=B.R[r]
p=B.t[r]
s=A.n(s,q,p)}if(b){q=A.n(s,"\u066b",".")
s=A.n(q,"\u060c",".")}return s},
ru(a,b){var s=B.a.k(a),r=B.a.k(b)
if(s.length===0||r.length===0)return!1
if(s===r)return!0
return A.di(s,r)},
di(a,b){var s=B.a.k(a),r=B.a.k(b),q=s.length<=r.length?new A.aR(s,r):new A.aR(r,s),p=q.a,o=q.b,n=$.o1()
if(n.b.test(p)){n=$.nV()
n=n.b.test(o)&&B.a.B(o,p)}else n=!1
return n},
rL(a,b){var s,r,q=B.a.k(a),p=B.a.k(b),o=A.e("^\\d+$",!0,!1).b
if(o.test(q))o=!o.test(p)
else o=!0
if(o)return!1
s=q.length===14?q:p
r=s===q?p:q
if(s.length!==14||r.length!==13)return!1
return B.a.L(s,1,13)===B.a.L(r,0,12)},
ne(a,b,c){var s=A.oD(a,b+1,0)
while(A.p2(s)!==c)s=s.ae(-864e8)
return s},
rv(a){var s,r,q=a.cr()
if(A.a9(q)<2023)return 2
s=A.ne(A.a9(q),4,5).ae(-72e8)
r=A.ne(A.a9(q),10,4).ae(756e8)
return!q.a5(s)&&q.a5(r)?3:2},
dj(a){var s=a.cr(),r=s.ae(A.mg(A.rv(s),0,0).a)
return A.a7(A.a9(r),A.ay(r),A.ax(r))},
kp(a){return A.a9(a)*1e4+A.ay(a)*100+A.ax(a)}},B={}
var w=[A,J,B]
var $={}
A.l5.prototype={}
J.dC.prototype={
ai(a,b){return a===b},
gM(a){return A.cy(a)},
t(a){return"Instance of '"+A.dU(a)+"'"},
gT(a){return A.bN(A.lz(this))}}
J.dF.prototype={
t(a){return String(a)},
gM(a){return a?519018:218159},
gT(a){return A.bN(t.y)},
$iL:1,
$il:1}
J.cl.prototype={
ai(a,b){return null==b},
t(a){return"null"},
gM(a){return 0},
$iL:1}
J.Z.prototype={$iX:1}
J.bh.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.dT.prototype={}
J.bE.prototype={}
J.aG.prototype={
t(a){var s=a[$.nE()]
if(s==null)s=a[$.kR()]
if(s==null)return this.cA(a)
return"JavaScript function for "+J.p(s)},
$ibv:1}
J.cm.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.cn.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.D.prototype={
m(a,b){A.x(a).c.a(b)
a.$flags&1&&A.bQ(a,29)
a.push(b)},
az(a,b,c){var s
A.x(a).c.a(c)
a.$flags&1&&A.bQ(a,"insert",2)
s=a.length
if(b>s)throw A.i(A.lm(b,null))
a.splice(b,0,c)},
X(a,b){var s=A.x(a)
return new A.u(a,s.i("l(1)").a(b),s.i("u<1>"))},
C(a,b){var s
A.x(a).i("d<1>").a(b)
a.$flags&1&&A.bQ(a,"addAll",2)
if(Array.isArray(b)){this.cF(a,b)
return}for(s=J.E(b);s.l();)a.push(s.gp())},
cF(a,b){var s,r
t.gn.a(b)
s=b.length
if(s===0)return
if(a===b)throw A.i(A.a4(a))
for(r=0;r<s;++r)a.push(b[r])},
ac(a,b,c){var s=A.x(a)
return new A.C(a,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("C<1,2>"))},
I(a,b){var s,r=A.aw(a.length,"",!1,t.N)
for(s=0;s<a.length;++s)this.q(r,s,A.j(a[s]))
return r.join(b)},
V(a,b,c,d){var s,r,q
d.a(b)
A.x(a).A(d).i("1(1,2)").a(c)
s=a.length
for(r=b,q=0;q<s;++q){r=c.$2(r,a[q])
if(a.length!==s)throw A.i(A.a4(a))}return r},
Z(a,b){if(!(b>=0&&b<a.length))return A.a(a,b)
return a[b]},
aR(a,b,c){var s=a.length
if(b>s)throw A.i(A.ah(b,0,s,"start",null))
if(c==null)c=s
else if(c<b||c>s)throw A.i(A.ah(c,b,s,"end",null))
if(b===c)return A.f([],A.x(a))
return A.f(a.slice(b,c),A.x(a))},
aQ(a,b){return this.aR(a,b,null)},
gE(a){if(a.length>0)return a[0]
throw A.i(A.dD())},
gaA(a){var s=a.length
if(s>0)return a[s-1]
throw A.i(A.dD())},
gaO(a){var s=a.length
if(s===1){if(0>=s)return A.a(a,0)
return a[0]}if(s===0)throw A.i(A.dD())
throw A.i(A.oP())},
ci(a,b,c,d){var s
A.x(a).i("1?").a(d)
a.$flags&2&&A.bQ(a,"fillRange")
A.j0(b,c,a.length)
for(s=b;s<c;++s)a[s]=d},
v(a,b){var s,r
A.x(a).i("l(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(b.$1(a[r]))return!0
if(a.length!==s)throw A.i(A.a4(a))}return!1},
ag(a,b){var s,r
A.x(a).i("l(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(!b.$1(a[r]))return!1
if(a.length!==s)throw A.i(A.a4(a))}return!0},
a2(a,b){var s,r,q,p,o,n=A.x(a)
n.i("b(1,1)?").a(b)
a.$flags&2&&A.bQ(a,"sort")
s=a.length
if(s<2)return
if(b==null)b=J.qI()
if(s===2){r=a[0]
q=a[1]
n=b.$2(r,q)
if(typeof n!=="number")return n.ad()
if(n>0){a[0]=q
a[1]=r}return}p=0
if(n.c.b(null))for(o=0;o<a.length;++o)if(a[o]===void 0){a[o]=null;++p}a.sort(A.dk(b,2))
if(p>0)this.d_(a,p)},
ak(a){return this.a2(a,null)},
d_(a,b){var s,r=a.length
for(;s=r-1,r>0;r=s)if(a[s]===null){a[s]=void 0;--b
if(b===0)break}},
br(a,b){var s,r=a.length
if(0>=r)return-1
for(s=0;s<r;++s){if(!(s<a.length))return A.a(a,s)
if(J.M(a[s],b))return s}return-1},
b1(a,b){var s,r=a.length,q=r-1
if(q<0)return-1
q<r
for(s=q;s>=0;--s){if(!(s<a.length))return A.a(a,s)
if(J.M(a[s],b))return s}return-1},
h(a,b){var s
for(s=0;s<a.length;++s)if(J.M(a[s],b))return!0
return!1},
gJ(a){return a.length===0},
gS(a){return a.length!==0},
t(a){return A.l4(a,"[","]")},
gu(a){return new J.bs(a,a.length,A.x(a).i("bs<1>"))},
gM(a){return A.cy(a)},
gn(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.i(A.es(a,b))
return a[b]},
q(a,b,c){A.x(a).c.a(c)
a.$flags&2&&A.bQ(a)
if(!(b>=0&&b<a.length))throw A.i(A.es(a,b))
a[b]=c},
cs(a,b){return new A.bG(a,b.i("bG<0>"))},
$iv:1,
$id:1,
$iq:1}
J.dE.prototype={
dK(a){var s,r,q
if(!Array.isArray(a))return null
s=a.$flags|0
if((s&4)!==0)r="const, "
else if((s&2)!==0)r="unmodifiable, "
else r=(s&1)!==0?"fixed, ":""
q="Instance of '"+A.dU(a)+"'"
if(r==="")return q
return q+" ("+r+"length: "+a.length+")"}}
J.fl.prototype={}
J.bs.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=q.length
if(r.b!==p){q=A.z(q)
throw A.i(q)}s=r.c
if(s>=p){r.d=null
return!1}r.d=q[s]
r.c=s+1
return!0},
$iG:1}
J.bX.prototype={
P(a,b){var s
A.d7(b)
if(a<b)return-1
else if(a>b)return 1
else if(a===b){if(a===0){s=this.gb0(b)
if(this.gb0(a)===s)return 0
if(this.gb0(a))return-1
return 1}return 0}else if(isNaN(a)){if(isNaN(b))return 0
return 1}else return-1},
gb0(a){return a===0?1/a<0:a<0},
D(a){var s
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){s=a<0?Math.ceil(a):Math.floor(a)
return s+0}throw A.i(A.aH(""+a+".toInt()"))},
cj(a){var s,r
if(a>=0){if(a<=2147483647)return a|0}else if(a>=-2147483648){s=a|0
return a===s?s:s-1}r=Math.floor(a)
if(isFinite(r))return r
throw A.i(A.aH(""+a+".floor()"))},
dI(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.i(A.aH(""+a+".round()"))},
aB(a){if(a<0)return-Math.round(-a)
else return Math.round(a)},
au(a,b,c){if(B.d.P(b,c)>0)throw A.i(A.dh(b))
if(this.P(a,b)<0)return b
if(this.P(a,c)>0)return c
return a},
cq(a,b){var s
if(b>20)throw A.i(A.ah(b,0,20,"fractionDigits",null))
s=a.toFixed(b)
if(a===0&&this.gb0(a))return"-"+s
return s},
t(a){if(a===0&&1/a<0)return"-0.0"
else return""+a},
gM(a){var s,r,q,p,o=a|0
if(a===o)return o&536870911
s=Math.abs(a)
r=Math.log(s)/0.6931471805599453|0
q=Math.pow(2,r)
p=s<1?s/q:q/s
return((p*9007199254740992|0)+(p*3542243181176521|0))*599197+r*1259&536870911},
aj(a,b){var s=a%b
if(s===0)return 0
if(s>0)return s
return s+b},
aq(a,b){if((a|0)===a)if(b>=1||b<-1)return a/b|0
return this.c4(a,b)},
a_(a,b){return(a|0)===a?a/b|0:this.c4(a,b)},
c4(a,b){var s=a/b
if(s>=-2147483648&&s<=2147483647)return s|0
if(s>0){if(s!==1/0)return Math.floor(s)}else if(s>-1/0)return Math.ceil(s)
throw A.i(A.aH("Result of truncating division is "+A.j(s)+": "+A.j(a)+" ~/ "+A.j(b)))},
bl(a,b){var s
if(a>0)s=this.d3(a,b)
else{s=b>31?31:b
s=a>>s>>>0}return s},
d3(a,b){return b>31?0:a>>>b},
gT(a){return A.bN(t.o)},
$iau:1,
$it:1,
$iat:1}
J.ck.prototype={
gT(a){return A.bN(t.S)},
$iL:1,
$ib:1}
J.dG.prototype={
gT(a){return A.bN(t.i)},
$iL:1}
J.b3.prototype={
aY(a,b,c){var s=b.length
if(c>s)throw A.i(A.ah(c,0,s,null,null))
return new A.ek(b,a,c)},
a8(a,b){return this.aY(a,b,0)},
aa(a,b){var s=b.length,r=a.length
if(s>r)return!1
return b===this.H(a,r-s)},
a3(a,b){var s
if(typeof b=="string")return A.f(a.split(b),t.s)
else{if(b instanceof A.bw){s=b.e
s=!(s==null?b.e=b.cM():s)}else s=!1
if(s)return A.f(a.split(b.b),t.s)
else return this.cP(a,b)}},
dH(a,b,c,d){var s=A.j0(b,c,a.length)
return a.substring(0,b)+d+a.substring(s)},
cP(a,b){var s,r,q,p,o,n,m=A.f([],t.s)
for(s=J.kU(b,a),s=s.gu(s),r=0,q=1;s.l();){p=s.gp()
o=p.gba()
n=p.gaH()
q=n-o
if(q===0&&r===o)continue
B.b.m(m,this.L(a,r,o))
r=n}if(r<a.length||q>0)B.b.m(m,this.H(a,r))
return m},
B(a,b){var s=b.length
if(s>a.length)return!1
return b===a.substring(0,s)},
L(a,b,c){return a.substring(b,A.j0(b,c,a.length))},
H(a,b){return this.L(a,b,null)},
k(a){var s,r,q,p=a.trim(),o=p.length
if(o===0)return p
if(0>=o)return A.a(p,0)
if(p.charCodeAt(0)===133){s=J.oU(p,1)
if(s===o)return""}else s=0
r=o-1
if(!(r>=0))return A.a(p,r)
q=p.charCodeAt(r)===133?J.oV(p,r):o
if(s===0&&q===o)return p
return p.substring(s,q)},
cv(a,b){var s,r
if(0>=b)return""
if(b===1||a.length===0)return a
if(b!==b>>>0)throw A.i(B.I)
for(s=a,r="";;){if((b&1)===1)r=s+r
b=b>>>1
if(b===0)break
s+=s}return r},
b3(a,b,c){var s=b-a.length
if(s<=0)return a
return this.cv(c,s)+a},
br(a,b){var s=a.indexOf(b,0)
return s},
b1(a,b){var s=a.length,r=b.length
if(s+r>s)s-=r
return a.lastIndexOf(b,s)},
cb(a,b,c){var s
t.eh.a(b)
s=a.length
if(c>s)throw A.i(A.ah(c,0,s,null,null))
return A.P(a,b,c)},
h(a,b){return this.cb(a,b,0)},
P(a,b){var s
A.h(b)
if(a===b)s=0
else s=a<b?-1:1
return s},
t(a){return a},
gM(a){var s,r,q
for(s=a.length,r=0,q=0;q<s;++q){r=r+a.charCodeAt(q)&536870911
r=r+((r&524287)<<10)&536870911
r^=r>>6}r=r+((r&67108863)<<3)&536870911
r^=r>>11
return r+((r&16383)<<15)&536870911},
gT(a){return A.bN(t.N)},
gn(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.i(A.es(a,b))
return a[b]},
$iL:1,
$iau:1,
$ic_:1,
$ic:1}
A.cq.prototype={
t(a){return"LateInitializationError: "+this.a}}
A.bu.prototype={
gn(a){return this.a.length},
j(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.a(s,b)
return s.charCodeAt(b)}}
A.jG.prototype={}
A.v.prototype={}
A.w.prototype={
gu(a){var s=this
return new A.am(s,s.gn(s),A.r(s).i("am<w.E>"))},
gJ(a){return this.gn(this)===0},
I(a,b){var s,r,q,p=this,o=p.gn(p)
if(b.length!==0){if(o===0)return""
s=A.j(p.Z(0,0))
if(o!==p.gn(p))throw A.i(A.a4(p))
for(r=s,q=1;q<o;++q){r=r+b+A.j(p.Z(0,q))
if(o!==p.gn(p))throw A.i(A.a4(p))}return r.charCodeAt(0)==0?r:r}else{for(q=0,r="";q<o;++q){r+=A.j(p.Z(0,q))
if(o!==p.gn(p))throw A.i(A.a4(p))}return r.charCodeAt(0)==0?r:r}},
X(a,b){return this.R(0,A.r(this).i("l(w.E)").a(b))},
ac(a,b,c){var s=A.r(this)
return new A.C(this,s.A(c).i("1(w.E)").a(b),s.i("@<w.E>").A(c).i("C<1,2>"))}}
A.bD.prototype={
cB(a,b,c,d){var s,r=this.b
A.cF(r,"start")
s=this.c
if(s!=null){A.cF(s,"end")
if(r>s)throw A.i(A.ah(r,0,s,"start",null))}},
gcQ(){var s=J.a0(this.a),r=this.c
if(r==null||r>s)return s
return r},
gd4(){var s=J.a0(this.a),r=this.b
if(r>s)return s
return r},
gn(a){var s,r=J.a0(this.a),q=this.b
if(q>=r)return 0
s=this.c
if(s==null||s>=r)return r-q
return s-q},
Z(a,b){var s=this,r=s.gd4()+b
if(b<0||r>=s.gcQ())throw A.i(A.fk(b,s.gn(0),s,null,"index"))
return J.lP(s.a,r)}}
A.am.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=J.V(q),o=p.gn(q)
if(r.b!==o)throw A.i(A.a4(q))
s=r.c
if(s>=o){r.d=null
return!1}r.d=p.Z(q,s);++r.c
return!0},
$iG:1}
A.b6.prototype={
gu(a){return new A.cs(J.E(this.a),this.b,A.r(this).i("cs<1,2>"))},
gn(a){return J.a0(this.a)}}
A.b1.prototype={$iv:1}
A.cs.prototype={
l(){var s=this,r=s.b
if(r.l()){s.a=s.c.$1(r.gp())
return!0}s.a=null
return!1},
gp(){var s=this.a
return s==null?this.$ti.y[1].a(s):s},
$iG:1}
A.C.prototype={
gn(a){return J.a0(this.a)},
Z(a,b){return this.b.$1(J.lP(this.a,b))}}
A.u.prototype={
gu(a){return new A.bF(J.E(this.a),this.b,this.$ti.i("bF<1>"))}}
A.bF.prototype={
l(){var s,r
for(s=this.a,r=this.b;s.l();)if(r.$1(s.gp()))return!0
return!1},
gp(){return this.a.gp()},
$iG:1}
A.jM.prototype={
gu(a){var s=this.a
return new A.cK(s.gu(s),this.b,A.r(this).i("cK<1>"))}}
A.cK.prototype={
l(){if(--this.b>=0)return this.a.l()
this.b=-1
return!1},
gp(){if(this.b<0){this.$ti.c.a(null)
return null}return this.a.gp()},
$iG:1}
A.jH.prototype={
gu(a){var s=this.a
return new A.cI(s.gu(s),this.b,A.r(this).i("cI<1>"))}}
A.cI.prototype={
l(){var s,r
for(s=this.a,r=0;r<this.b;++r)s.l()
this.b=0
return s.l()},
gp(){return this.a.gp()},
$iG:1}
A.bG.prototype={
gu(a){return new A.cN(J.E(this.a),this.$ti.i("cN<1>"))}}
A.cN.prototype={
l(){var s,r
for(s=this.a,r=this.$ti.c;s.l();)if(r.b(s.gp()))return!0
return!1},
gp(){return this.$ti.c.a(this.a.gp())},
$iG:1}
A.W.prototype={
sn(a,b){throw A.i(A.aH("Cannot change the length of a fixed-length list"))},
m(a,b){A.aK(a).i("W.E").a(b)
throw A.i(A.aH("Cannot add to a fixed-length list"))}}
A.bl.prototype={
q(a,b,c){A.r(this).i("bl.E").a(c)
throw A.i(A.aH("Cannot modify an unmodifiable list"))},
sn(a,b){throw A.i(A.aH("Cannot change the length of an unmodifiable list"))},
m(a,b){A.r(this).i("bl.E").a(b)
throw A.i(A.aH("Cannot add to an unmodifiable list"))}}
A.c1.prototype={}
A.eh.prototype={
gn(a){return J.a0(this.a)},
Z(a,b){var s=J.a0(this.a)
if(0>b||b>=s)A.aZ(A.fk(b,s,this,null,"index"))
return b}}
A.cr.prototype={
j(a,b){return this.a0(b)?J.bf(this.a,A.aj(b)):null},
gn(a){return J.a0(this.a)},
gab(){return new A.eh(this.a)},
gJ(a){return J.dn(this.a)},
a0(a){return A.er(a)&&a>=0&&a<J.a0(this.a)},
a1(a,b){var s,r,q,p
this.$ti.i("~(b,1)").a(b)
s=this.a
r=J.V(s)
q=r.gn(s)
for(p=0;p<q;++p){b.$2(p,r.j(s,p))
if(q!==r.gn(s))throw A.i(A.a4(s))}}}
A.aR.prototype={$r:"+(1,2)",$s:1}
A.cW.prototype={
gbm(){return this.a},
gaI(){return this.b},
$r:"+barcode,name(1,2)",
$s:2}
A.ai.prototype={$r:"+brands,company(1,2)",$s:3}
A.c5.prototype={$r:"+eligibleNet,invoiceNet(1,2)",$s:4}
A.cX.prototype={$r:"+indices,results(1,2)",$s:5}
A.bc.prototype={
gaI(){return this.a},
$r:"+name,size(1,2)",
$s:6}
A.ch.prototype={
gJ(a){return this.gn(this)===0},
t(a){return A.la(this)},
$iK:1}
A.ci.prototype={
gn(a){return this.b.length},
gcV(){var s=this.$keys
if(s==null){s=Object.keys(this.a)
this.$keys=s}return s},
a0(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
j(a,b){if(!this.a0(b))return null
return this.b[this.a[b]]},
a1(a,b){var s,r,q,p
this.$ti.i("~(1,2)").a(b)
s=this.gcV()
r=this.b
for(q=s.length,p=0;p<q;++p)b.$2(s[p],r[p])}}
A.bI.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c
if(r>=s.b){s.d=null
return!1}s.d=s.a[r]
s.c=r+1
return!0},
$iG:1}
A.bW.prototype={
m(a,b){A.r(this).c.a(b)
A.md()},
bx(a,b){A.md()}}
A.ak.prototype={
gn(a){return this.b},
gJ(a){return this.b===0},
gS(a){return this.b!==0},
gu(a){var s,r=this,q=r.$keys
if(q==null){q=Object.keys(r.a)
r.$keys=q}s=q
return new A.bI(s,s.length,r.$ti.i("bI<1>"))},
h(a,b){if(typeof b!="string")return!1
if("__proto__"===b)return!1
return this.a.hasOwnProperty(b)}}
A.b2.prototype={
gn(a){return this.a.length},
gJ(a){return this.a.length===0},
gS(a){return this.a.length!==0},
gu(a){var s=this.a
return new A.bI(s,s.length,this.$ti.i("bI<1>"))},
cU(){var s,r,q,p,o=this,n=o.$map
if(n==null){n=new A.co(o.$ti.i("co<1,1>"))
for(s=o.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.z)(s),++q){p=s[q]
n.q(0,p,p)}o.$map=n}return n},
h(a,b){return this.cU().a0(b)}}
A.fw.prototype={
$0(){return B.c.cj(1000*this.a.now())},
$S:16}
A.cH.prototype={}
A.jN.prototype={
a7(a){var s,r,q=this,p=new RegExp(q.a).exec(a)
if(p==null)return null
s=Object.create(null)
r=q.b
if(r!==-1)s.arguments=p[r+1]
r=q.c
if(r!==-1)s.argumentsExpr=p[r+1]
r=q.d
if(r!==-1)s.expr=p[r+1]
r=q.e
if(r!==-1)s.method=p[r+1]
r=q.f
if(r!==-1)s.receiver=p[r+1]
return s}}
A.cx.prototype={
t(a){return"Null check operator used on a null value"}}
A.dH.prototype={
t(a){var s,r=this,q="NoSuchMethodError: method not found: '",p=r.b
if(p==null)return"NoSuchMethodError: "+r.a
s=r.c
if(s==null)return q+p+"' ("+r.a+")"
return q+p+"' on '"+s+"' ("+r.a+")"}}
A.e5.prototype={
t(a){var s=this.a
return s.length===0?"Error":"Error: "+s}}
A.fv.prototype={
t(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.cj.prototype={}
A.cZ.prototype={
t(a){var s,r=this.b
if(r!=null)return r
r=this.a
s=r!==null&&typeof r==="object"?r.stack:null
return this.b=s==null?"":s},
$iae:1}
A.bg.prototype={
t(a){var s=this.constructor,r=s==null?null:s.name
return"Closure '"+A.nA(r==null?"unknown":r)+"'"},
$ibv:1,
gdO(){return this},
$C:"$1",
$R:1,
$D:null}
A.dt.prototype={$C:"$0",$R:0}
A.du.prototype={$C:"$2",$R:2}
A.e3.prototype={}
A.e0.prototype={
t(a){var s=this.$static_name
if(s==null)return"Closure of unknown static method"
return"Closure '"+A.nA(s)+"'"}}
A.bU.prototype={
ai(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.bU))return!1
return this.$_target===b.$_target&&this.a===b.a},
gM(a){return(A.lJ(this.a)^A.cy(this.$_target))>>>0},
t(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.dU(this.a)+"'")}}
A.e_.prototype={
t(a){return"RuntimeError: "+this.a}}
A.aM.prototype={
gn(a){return this.a},
gJ(a){return this.a===0},
gab(){return new A.aN(this,A.r(this).i("aN<1>"))},
a0(a){var s,r
if(typeof a=="string"){s=this.b
if(s==null)return!1
return s[a]!=null}else if(typeof a=="number"&&(a&0x3fffffff)===a){r=this.c
if(r==null)return!1
return r[a]!=null}else return this.dB(a)},
dB(a){var s=this.d
if(s==null)return!1
return this.b_(s[this.aZ(a)],a)>=0},
C(a,b){A.r(this).i("K<1,2>").a(b).a1(0,new A.fm(this))},
j(a,b){var s,r,q,p,o=null
if(typeof b=="string"){s=this.b
if(s==null)return o
r=s[b]
q=r==null?o:r.b
return q}else if(typeof b=="number"&&(b&0x3fffffff)===b){p=this.c
if(p==null)return o
r=p[b]
q=r==null?o:r.b
return q}else return this.dC(b)},
dC(a){var s,r,q=this.d
if(q==null)return null
s=q[this.aZ(a)]
r=this.b_(s,a)
if(r<0)return null
return s[r].b},
q(a,b,c){var s,r,q=this,p=A.r(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"){s=q.b
q.bC(s==null?q.b=q.bi():s,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){r=q.c
q.bC(r==null?q.c=q.bi():r,b,c)}else q.dD(b,c)},
dD(a,b){var s,r,q,p,o=this,n=A.r(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=o.bi()
r=o.aZ(a)
q=s[r]
if(q==null)s[r]=[o.bj(a,b)]
else{p=o.b_(q,a)
if(p>=0)q[p].b=b
else q.push(o.bj(a,b))}},
aJ(a,b){var s,r,q=this,p=A.r(q)
p.c.a(a)
p.i("2()").a(b)
if(q.a0(a)){s=q.j(0,a)
return s==null?p.y[1].a(s):s}r=b.$0()
q.q(0,a,r)
return r},
av(a){var s=this
if(s.a>0){s.b=s.c=s.d=s.e=s.f=null
s.a=0
s.bR()}},
a1(a,b){var s,r,q=this
A.r(q).i("~(1,2)").a(b)
s=q.e
r=q.r
while(s!=null){b.$2(s.a,s.b)
if(r!==q.r)throw A.i(A.a4(q))
s=s.c}},
bC(a,b,c){var s,r=A.r(this)
r.c.a(b)
r.y[1].a(c)
s=a[b]
if(s==null)a[b]=this.bj(b,c)
else s.b=c},
bR(){this.r=this.r+1&1073741823},
bj(a,b){var s=this,r=A.r(s),q=new A.fq(r.c.a(a),r.y[1].a(b))
if(s.e==null)s.e=s.f=q
else s.f=s.f.c=q;++s.a
s.bR()
return q},
aZ(a){return J.aT(a)&1073741823},
b_(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.M(a[r].a,b))return r
return-1},
t(a){return A.la(this)},
bi(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
$il7:1}
A.fm.prototype={
$2(a,b){var s=this.a,r=A.r(s)
s.q(0,r.c.a(a),r.y[1].a(b))},
$S(){return A.r(this.a).i("~(1,2)")}}
A.fq.prototype={}
A.aN.prototype={
gn(a){return this.a.a},
gJ(a){return this.a.a===0},
gu(a){var s=this.a
return new A.b5(s,s.r,s.e,this.$ti.i("b5<1>"))}}
A.b5.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.a4(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.a
r.c=s.c
return!0}},
$iG:1}
A.al.prototype={
gn(a){return this.a.a},
gu(a){var s=this.a
return new A.as(s,s.r,s.e,this.$ti.i("as<1>"))}}
A.as.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.a4(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.b
r.c=s.c
return!0}},
$iG:1}
A.a8.prototype={
gn(a){return this.a.a},
gu(a){var s=this.a
return new A.b4(s,s.r,s.e,this.$ti.i("b4<1,2>"))}}
A.b4.prototype={
gp(){var s=this.d
s.toString
return s},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.a4(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=new A.T(s.a,s.b,r.$ti.i("T<1,2>"))
r.c=s.c
return!0}},
$iG:1}
A.co.prototype={
aZ(a){return A.rz(a)&1073741823},
b_(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.M(a[r].a,b))return r
return-1}}
A.ky.prototype={
$1(a){return this.a(a)},
$S:17}
A.kz.prototype={
$2(a,b){return this.a(a,b)},
$S:30}
A.kA.prototype={
$1(a){return this.a(A.h(a))},
$S:29}
A.aB.prototype={
t(a){return this.c6(!1)},
c6(a){var s,r,q,p,o,n=this.cS(),m=this.bQ(),l=(a?"Record ":"")+"("
for(s=n.length,r="",q=0;q<s;++q,r=", "){l+=r
p=n[q]
if(typeof p=="string")l=l+p+": "
if(!(q<m.length))return A.a(m,q)
o=m[q]
l=a?l+A.ms(o):l+A.j(o)}l+=")"
return l.charCodeAt(0)==0?l:l},
cS(){var s,r=this.$s
while($.kb.length<=r)B.b.m($.kb,null)
s=$.kb[r]
if(s==null){s=this.cL()
B.b.q($.kb,r,s)}return s},
cL(){var s,r,q,p=this.$r,o=p.indexOf("("),n=p.substring(1,o),m=p.substring(o),l=m==="()"?0:m.replace(/[^,]/g,"").length+1,k=t.K,j=J.mj(l,k)
for(s=0;s<l;++s)j[s]=s
if(n!==""){r=n.split(",")
s=r.length
for(q=l;s>0;){--q;--s
B.b.q(j,q,r[s])}}j=A.by(j,!1,k)
j.$flags=3
return j}}
A.aQ.prototype={
bQ(){return[this.a,this.b]},
ai(a,b){if(b==null)return!1
return b instanceof A.aQ&&this.$s===b.$s&&J.M(this.a,b.a)&&J.M(this.b,b.b)},
gM(a){return A.mp(this.$s,this.a,this.b,B.i)}}
A.bw.prototype={
t(a){return"RegExp/"+this.a+"/"+this.b.flags},
gbS(){var s=this,r=s.c
if(r!=null)return r
r=s.b
return s.c=A.ml(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"g")},
cM(){var s,r=this.a
if(!B.a.h(r,"("))return!1
s=this.b.unicode?"u":""
return new RegExp("(?:)|"+r,s).exec("").length>1},
G(a){var s=this.b.exec(a)
if(s==null)return null
return new A.cR(s)},
aY(a,b,c){var s=b.length
if(c>s)throw A.i(A.ah(c,0,s,null,null))
return new A.e7(this,b,c)},
a8(a,b){return this.aY(0,b,0)},
cR(a,b){var s,r=this.gbS()
if(r==null)r=A.aY(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.cR(s)},
$ic_:1,
$ipQ:1}
A.cR.prototype={
gba(){return this.b.index},
gaH(){var s=this.b
return s.index+s[0].length},
K(a){var s=this.b
if(!(a<s.length))return A.a(s,a)
return s[a]},
$iaV:1,
$ibB:1}
A.e7.prototype={
gu(a){return new A.c3(this.a,this.b,this.c)}}
A.c3.prototype={
gp(){var s=this.d
return s==null?t.e.a(s):s},
l(){var s,r,q,p,o,n,m=this,l=m.b
if(l==null)return!1
s=m.c
r=l.length
if(s<=r){q=m.a
p=q.cR(l,s)
if(p!=null){m.d=p
o=p.gaH()
if(p.b.index===o){s=!1
if(q.b.unicode){q=m.c
n=q+1
if(n<r){if(!(q>=0&&q<r))return A.a(l,q)
q=l.charCodeAt(q)
if(q>=55296&&q<=56319){if(!(n>=0))return A.a(l,n)
s=l.charCodeAt(n)
s=s>=56320&&s<=57343}}}o=(s?o+1:o)+1}m.c=o
return!0}}m.b=m.d=null
return!1},
$iG:1}
A.e2.prototype={
gaH(){return this.a+this.c.length},
K(a){if(a!==0)A.aZ(A.lm(a,null))
return this.c},
$iaV:1,
gba(){return this.a}}
A.ek.prototype={
gu(a){return new A.el(this.a,this.b,this.c)}}
A.el.prototype={
l(){var s,r,q=this,p=q.c,o=q.b,n=o.length,m=q.a,l=m.length
if(p+n>l){q.d=null
return!1}s=m.indexOf(o,p)
if(s<0){q.c=l+1
q.d=null
return!1}r=s+n
q.d=new A.e2(s,o)
q.c=r===q.c?r+1:r
return!0},
gp(){var s=this.d
s.toString
return s},
$iG:1}
A.k6.prototype={}
A.bY.prototype={
gT(a){return B.aN},
$iL:1}
A.cv.prototype={}
A.dJ.prototype={
gT(a){return B.aO},
$iL:1}
A.bZ.prototype={
gn(a){return a.length},
$iav:1}
A.ct.prototype={
j(a,b){A.bd(b,a,a.length)
return a[b]},
q(a,b,c){A.aJ(c)
a.$flags&2&&A.bQ(a)
A.bd(b,a,a.length)
a[b]=c},
$iv:1,
$id:1,
$iq:1}
A.cu.prototype={
q(a,b,c){A.aj(c)
a.$flags&2&&A.bQ(a)
A.bd(b,a,a.length)
a[b]=c},
$iv:1,
$id:1,
$iq:1}
A.dK.prototype={
gT(a){return B.aP},
$iL:1}
A.dL.prototype={
gT(a){return B.aQ},
$iL:1}
A.dM.prototype={
gT(a){return B.aR},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.dN.prototype={
gT(a){return B.aS},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.dO.prototype={
gT(a){return B.aT},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.dP.prototype={
gT(a){return B.aV},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.dQ.prototype={
gT(a){return B.aW},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.cw.prototype={
gT(a){return B.aX},
gn(a){return a.length},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.dR.prototype={
gT(a){return B.aY},
gn(a){return a.length},
j(a,b){A.bd(b,a,a.length)
return a[b]},
$iL:1}
A.cS.prototype={}
A.cT.prototype={}
A.cU.prototype={}
A.cV.prototype={}
A.aO.prototype={
i(a){return A.d4(v.typeUniverse,this,a)},
A(a){return A.n2(v.typeUniverse,this,a)}}
A.ed.prototype={}
A.en.prototype={
t(a){return A.aD(this.a,null)}}
A.ec.prototype={
t(a){return this.a}}
A.d0.prototype={$ib7:1}
A.jQ.prototype={
$1(a){var s=this.a,r=s.a
s.a=null
r.$0()},
$S:18}
A.jP.prototype={
$1(a){var s,r
this.a.a=t.M.a(a)
s=this.b
r=this.c
s.firstChild?s.removeChild(r):s.appendChild(r)},
$S:69}
A.jR.prototype={
$0(){this.a.$0()},
$S:12}
A.jS.prototype={
$0(){this.a.$0()},
$S:12}
A.d_.prototype={
cC(a,b){if(self.setTimeout!=null)self.setTimeout(A.dk(new A.kh(this,b),0),a)
else throw A.i(A.aH("`setTimeout()` not found."))},
cD(a,b){if(self.setTimeout!=null)self.setInterval(A.dk(new A.kg(this,a,Date.now(),b),0),a)
else throw A.i(A.aH("Periodic timer."))},
$iaP:1}
A.kh.prototype={
$0(){this.a.c=1
this.b.$0()},
$S:3}
A.kg.prototype={
$0(){var s,r=this,q=r.a,p=q.c+1,o=r.b
if(o>0){s=Date.now()-r.c
if(s>(p+1)*o)p=B.d.aq(s,o)}q.c=p
r.d.$1(q)},
$S:12}
A.e8.prototype={}
A.kk.prototype={
$1(a){return this.a.$2(0,a)},
$S:43}
A.kl.prototype={
$2(a,b){this.a.$2(1,new A.cj(a,t.l.a(b)))},
$S:44}
A.kt.prototype={
$2(a,b){this.a(A.aj(a),b)},
$S:53}
A.aC.prototype={
gp(){var s=this.b
return s==null?this.$ti.c.a(s):s},
d0(a,b){var s,r,q
a=A.aj(a)
b=b
s=this.a
for(;;)try{r=s(this,a,b)
return r}catch(q){b=q
a=1}},
l(){var s,r,q,p,o=this,n=null,m=0
for(;;){s=o.d
if(s!=null)try{if(s.l()){o.b=s.gp()
return!0}else o.d=null}catch(r){n=r
m=1
o.d=null}q=o.d0(m,n)
if(1===q)return!0
if(0===q){o.b=null
p=o.e
if(p==null||p.length===0){o.a=A.mY
return!1}if(0>=p.length)return A.a(p,-1)
o.a=p.pop()
m=0
n=null
continue}if(2===q){m=0
n=null
continue}if(3===q){n=o.c
o.c=null
p=o.e
if(p==null||p.length===0){o.b=null
o.a=A.mY
throw n
return!1}if(0>=p.length)return A.a(p,-1)
o.a=p.pop()
m=1
continue}throw A.i(A.mG("sync*"))}return!1},
dP(a){var s,r,q=this
if(a instanceof A.bm){s=a.a()
r=q.e
if(r==null)r=q.e=[]
B.b.m(r,q.a)
q.a=s
return 2}else{q.d=J.E(a)
return 2}},
$iG:1}
A.bm.prototype={
gu(a){return new A.aC(this.a(),this.$ti.i("aC<1>"))}}
A.aq.prototype={
t(a){return A.j(this.a)},
$iQ:1,
gaP(){return this.b}}
A.b9.prototype={
dE(a){if((this.c&15)!==6)return!0
return this.b.b.aD(t.al.a(this.d),a.a,t.y,t.K)},
dz(a){var s,r=this,q=r.e,p=null,o=t.z,n=t.K,m=a.a,l=r.b.b
if(t.W.b(q))p=l.co(q,m,a.b,o,n,t.l)
else p=l.aD(t.v.a(q),m,o,n)
try{o=r.$ti.i("2/").a(p)
return o}catch(s){if(t.eK.b(A.be(s))){if((r.c&1)!==0)throw A.i(A.bT("The error handler of Future.then must return a value of the returned future's type","onError"))
throw A.i(A.bT("The error handler of Future.catchError must return a value of the future's type","onError"))}else throw s}}}
A.aa.prototype={
b7(a,b,c){var s,r,q,p=this.$ti
p.A(c).i("1/(2)").a(a)
s=$.R
if(s===B.e){if(b!=null&&!t.W.b(b)&&!t.v.b(b))throw A.i(A.kV(b,"onError",u.c))}else{a=s.b5(a,c.i("0/"),p.c)
if(b!=null)b=A.r_(b,s)}r=new A.aa($.R,c.i("aa<0>"))
q=b==null?1:3
this.aS(new A.b9(r,q,a,b,p.i("@<1>").A(c).i("b9<1,2>")))
return r},
cp(a,b){return this.b7(a,null,b)},
c5(a,b,c){var s,r=this.$ti
r.A(c).i("1/(2)").a(a)
s=new A.aa($.R,c.i("aa<0>"))
this.aS(new A.b9(s,19,a,b,r.i("@<1>").A(c).i("b9<1,2>")))
return s},
d2(a){this.a=this.a&1|16
this.c=a},
aT(a){this.a=a.a&30|this.a&1
this.c=a.c},
aS(a){var s,r=this,q=r.a
if(q<=3){a.a=t.F.a(r.c)
r.c=a}else{if((q&4)!==0){s=t._.a(r.c)
if((s.a&24)===0){s.aS(a)
return}r.aT(s)}r.b.ap(new A.jX(r,a))}},
bU(a){var s,r,q,p,o,n,m=this,l={}
l.a=a
if(a==null)return
s=m.a
if(s<=3){r=t.F.a(m.c)
m.c=a
if(r!=null){q=a.a
for(p=a;q!=null;p=q,q=o)o=q.a
p.a=r}}else{if((s&4)!==0){n=t._.a(m.c)
if((n.a&24)===0){n.bU(a)
return}m.aT(n)}l.a=m.aW(a)
m.b.ap(new A.k0(l,m))}},
aV(){var s=t.F.a(this.c)
this.c=null
return this.aW(s)},
aW(a){var s,r,q
for(s=a,r=null;s!=null;r=s,s=q){q=s.a
s.a=r}return r},
bI(a){var s,r=this
r.$ti.c.a(a)
s=r.aV()
r.a=8
r.c=a
A.c4(r,s)},
cK(a){var s,r,q,p=this
if((a.a&16)!==0){s=p.b
r=a.b
s=!(s===r||s.gan()===r.gan())}else s=!1
if(s)return
q=p.aV()
p.aT(a)
A.c4(p,q)},
be(a){var s=this.aV()
this.d2(a)
A.c4(this,s)},
cG(a){var s=this.$ti
s.i("1/").a(a)
if(s.i("aL<1>").b(a)){this.bE(a)
return}this.cH(a)},
cH(a){var s=this
s.$ti.c.a(a)
s.a^=2
s.b.ap(new A.jZ(s,a))},
bE(a){A.lr(this.$ti.i("aL<1>").a(a),this,!1)
return},
bD(a){this.a^=2
this.b.ap(new A.jY(this,a))},
$iaL:1}
A.jX.prototype={
$0(){A.c4(this.a,this.b)},
$S:3}
A.k0.prototype={
$0(){A.c4(this.b,this.a.a)},
$S:3}
A.k_.prototype={
$0(){A.lr(this.a.a,this.b,!0)},
$S:3}
A.jZ.prototype={
$0(){this.a.bI(this.b)},
$S:3}
A.jY.prototype={
$0(){this.a.be(this.b)},
$S:3}
A.k3.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this,j=null
try{q=k.a.a
j=q.b.b.aC(t.fO.a(q.d),t.z)}catch(p){s=A.be(p)
r=A.bp(p)
if(k.c&&t.t.a(k.b.a.c).a===s){q=k.a
q.c=t.t.a(k.b.a.c)}else{q=s
o=r
if(o==null)o=A.kW(q)
n=k.a
n.c=new A.aq(q,o)
q=n}q.b=!0
return}if(j instanceof A.aa&&(j.a&24)!==0){if((j.a&16)!==0){q=k.a
q.c=t.t.a(j.c)
q.b=!0}return}if(j instanceof A.aa){m=k.b.a
l=new A.aa(m.b,m.$ti)
j.b7(new A.k4(l,m),new A.k5(l),t.H)
q=k.a
q.c=l
q.b=!1}},
$S:3}
A.k4.prototype={
$1(a){this.a.cK(this.b)},
$S:18}
A.k5.prototype={
$2(a,b){A.aY(a)
t.l.a(b)
this.a.be(new A.aq(a,b))},
$S:67}
A.k2.prototype={
$0(){var s,r,q,p,o,n,m,l
try{q=this.a
p=q.a
o=p.$ti
n=o.c
m=n.a(this.b)
q.c=p.b.b.aD(o.i("2/(1)").a(p.d),m,o.i("2/"),n)}catch(l){s=A.be(l)
r=A.bp(l)
q=s
p=r
if(p==null)p=A.kW(q)
o=this.a
o.c=new A.aq(q,p)
o.b=!0}},
$S:3}
A.k1.prototype={
$0(){var s,r,q,p,o,n,m,l=this
try{s=t.t.a(l.a.a.c)
p=l.b
if(p.a.dE(s)&&p.a.e!=null){p.c=p.a.dz(s)
p.b=!1}}catch(o){r=A.be(o)
q=A.bp(o)
p=t.t.a(l.a.a.c)
if(p.a===r){n=l.b
n.c=p
p=n}else{p=r
n=q
if(n==null)n=A.kW(p)
m=l.b
m.c=new A.aq(p,n)
p=m}p.b=!0}},
$S:3}
A.e9.prototype={}
A.ej.prototype={}
A.O.prototype={}
A.c6.prototype={
bk(a,b,c){var s,r,q,p,o,n,m,l,k,j
t.l.a(c)
l=this.gbh()
s=l.a
if(s===B.e){A.kq(b,c)
return}r=l.b
q=s.ga4()
k=s.gcn()
k.toString
p=k
o=$.R
try{$.R=p
r.$5(s,q,a,b,c)
$.R=o}catch(j){n=A.be(j)
m=A.bp(j)
$.R=o
k=b===n?c:m
p.bk(s,n,k)}},
$im:1}
A.eb.prototype={
gbM(){var s=this.at
return s==null?this.at=new A.c7(this):s},
ga4(){return this.ax.gbM()},
gan(){return this.as.a},
bz(a){var s,r,q
t.M.a(a)
try{this.aC(a,t.H)}catch(q){s=A.be(q)
r=A.bp(q)
this.bk(this,A.aY(s),t.l.a(r))}},
bn(a,b){return new A.jU(this,this.b4(b.i("0()").a(a),b),b)},
c9(a,b,c){return new A.jV(this,this.b5(b.i("@<0>").A(c).i("1(2)").a(a),b,c),c,b)},
c8(a){return new A.jT(this,this.b4(t.M.a(a),t.H))},
j(a,b){var s,r=this.ay,q=r.j(0,b)
if(q!=null||r.a0(b))return q
s=this.ax.j(0,b)
if(s!=null)r.q(0,b,s)
return s},
bq(a,b){this.bk(this,a,t.l.a(b))},
ck(a,b){var s=this.Q,r=s.a
return s.b.$5(r,r.ga4(),this,a,b)},
aC(a,b){var s,r
b.i("0()").a(a)
s=this.a
r=s.a
return s.b.$1$4(r,r.ga4(),this,a,b)},
aD(a,b,c,d){var s,r
c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
s=this.b
r=s.a
return s.b.$2$5(r,r.ga4(),this,a,b,c,d)},
co(a,b,c,d,e,f){var s,r
d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
s=this.c
r=s.a
return s.b.$3$6(r,r.ga4(),this,a,b,c,d,e,f)},
b4(a,b){var s,r
b.i("0()").a(a)
s=this.d
r=s.a
return s.b.$1$4(r,r.ga4(),this,a,b)},
b5(a,b,c){var s,r
b.i("@<0>").A(c).i("1(2)").a(a)
s=this.e
r=s.a
return s.b.$2$4(r,r.ga4(),this,a,b,c)},
bw(a,b,c,d){var s,r
b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)
s=this.f
r=s.a
return s.b.$3$4(r,r.ga4(),this,a,b,c,d)},
ap(a){var s,r
t.M.a(a)
s=this.w
r=s.a
return s.b.$4(r,r.ga4(),this,a)},
gc_(){return this.a},
gc1(){return this.b},
gc0(){return this.c},
gbX(){return this.d},
gbY(){return this.e},
gbW(){return this.f},
gbN(){return this.r},
gc2(){return this.w},
gbL(){return this.x},
gbK(){return this.y},
gbV(){return this.z},
gbO(){return this.Q},
gbh(){return this.as},
gcn(){return this.ax}}
A.jU.prototype={
$0(){return this.a.aC(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.jV.prototype={
$1(a){var s=this,r=s.c
return s.a.aD(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.jT.prototype={
$0(){return this.a.bz(this.b)},
$S:3}
A.ei.prototype={
gc_(){return B.b6},
gc1(){return B.b8},
gc0(){return B.b7},
gbX(){return B.b5},
gbY(){return B.b0},
gbW(){return B.ba},
gbN(){return B.b2},
gc2(){return B.b9},
gbL(){return B.b1},
gbK(){return B.b_},
gbV(){return B.b4},
gbO(){return B.b3},
gbh(){return B.aZ},
gcn(){return null},
gbM(){var s=$.kc
return s==null?$.kc=new A.c7(this):s},
ga4(){var s=$.kc
return s==null?$.kc=new A.c7(this):s},
gan(){return this},
bz(a){var s,r,q
t.M.a(a)
try{if(B.e===$.R){a.$0()
return}A.ks(null,null,this,a,t.H)}catch(q){s=A.be(q)
r=A.bp(q)
A.kq(A.aY(s),t.l.a(r))}},
bn(a,b){return new A.ke(this,b.i("0()").a(a),b)},
c9(a,b,c){return new A.kf(this,b.i("@<0>").A(c).i("1(2)").a(a),c,b)},
c8(a){return new A.kd(this,t.M.a(a))},
j(a,b){return null},
bq(a,b){A.kq(a,t.l.a(b))},
ck(a,b){return A.nf(null,null,this,a,b)},
aC(a,b){b.i("0()").a(a)
if($.R===B.e)return a.$0()
return A.ks(null,null,this,a,b)},
aD(a,b,c,d){c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
if($.R===B.e)return a.$1(b)
return A.lB(null,null,this,a,b,c,d)},
co(a,b,c,d,e,f){d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
if($.R===B.e)return a.$2(b,c)
return A.nj(null,null,this,a,b,c,d,e,f)},
b4(a,b){return b.i("0()").a(a)},
b5(a,b,c){return b.i("@<0>").A(c).i("1(2)").a(a)},
bw(a,b,c,d){return b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)},
ap(a){A.nk(null,null,this,t.M.a(a))}}
A.ke.prototype={
$0(){return this.a.aC(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.kf.prototype={
$1(a){var s=this,r=s.c
return s.a.aD(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.kd.prototype={
$0(){return this.a.bz(this.b)},
$S:3}
A.c7.prototype={$iB:1}
A.kr.prototype={
$0(){A.oH(this.a,this.b)},
$S:3}
A.ep.prototype={$ie6:1}
A.cO.prototype={
gn(a){return this.a},
gJ(a){return this.a===0},
gab(){return new A.cP(this,A.r(this).i("cP<1>"))},
a0(a){var s=this.cO(a)
return s},
cO(a){var s=this.d
if(s==null)return!1
return this.al(this.bP(s,a),a)>=0},
j(a,b){var s,r,q
if(typeof b=="string"&&b!=="__proto__"){s=this.b
r=s==null?null:A.mS(s,b)
return r}else if(typeof b=="number"&&(b&1073741823)===b){q=this.c
r=q==null?null:A.mS(q,b)
return r}else return this.cT(b)},
cT(a){var s,r,q=this.d
if(q==null)return null
s=this.bP(q,a)
r=this.al(s,a)
return r<0?null:s[r+1]},
q(a,b,c){var s,r,q=this,p=A.r(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
q.bG(s==null?q.b=A.ls():s,b,c)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
q.bG(r==null?q.c=A.ls():r,b,c)}else q.d1(b,c)},
d1(a,b){var s,r,q,p,o=this,n=A.r(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=A.ls()
r=o.ar(a)
q=s[r]
if(q==null){A.lt(s,r,[a,b]);++o.a
o.e=null}else{p=o.al(q,a)
if(p>=0)q[p+1]=b
else{q.push(a,b);++o.a
o.e=null}}},
a1(a,b){var s,r,q,p,o,n,m=this,l=A.r(m)
l.i("~(1,2)").a(b)
s=m.bJ()
for(r=s.length,q=l.c,l=l.y[1],p=0;p<r;++p){o=s[p]
q.a(o)
n=m.j(0,o)
b.$2(o,n==null?l.a(n):n)
if(s!==m.e)throw A.i(A.a4(m))}},
bJ(){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.e
if(h!=null)return h
h=A.aw(i.a,null,!1,t.z)
s=i.b
r=0
if(s!=null){q=Object.getOwnPropertyNames(s)
p=q.length
for(o=0;o<p;++o){h[r]=q[o];++r}}n=i.c
if(n!=null){q=Object.getOwnPropertyNames(n)
p=q.length
for(o=0;o<p;++o){h[r]=+q[o];++r}}m=i.d
if(m!=null){q=Object.getOwnPropertyNames(m)
p=q.length
for(o=0;o<p;++o){l=m[q[o]]
k=l.length
for(j=0;j<k;j+=2){h[r]=l[j];++r}}}return i.e=h},
bG(a,b,c){var s=A.r(this)
s.c.a(b)
s.y[1].a(c)
if(a[b]==null){++this.a
this.e=null}A.lt(a,b,c)},
ar(a){return J.aT(a)&1073741823},
bP(a,b){return a[this.ar(b)]},
al(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;r+=2)if(J.M(a[r],b))return r
return-1}}
A.cP.prototype={
gn(a){return this.a.a},
gJ(a){return this.a.a===0},
gu(a){var s=this.a
return new A.cQ(s,s.bJ(),this.$ti.i("cQ<1>"))}}
A.cQ.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.b,q=s.c,p=s.a
if(r!==p.e)throw A.i(A.a4(p))
else if(q>=r.length){s.d=null
return!1}else{s.d=r[q]
s.c=q+1
return!0}},
$iG:1}
A.ba.prototype={
gu(a){var s=this,r=new A.aA(s,s.r,A.r(s).i("aA<1>"))
r.c=s.e
return r},
gn(a){return this.a},
gJ(a){return this.a===0},
gS(a){return this.a!==0},
h(a,b){var s,r
if(typeof b=="string"&&b!=="__proto__"){s=this.b
if(s==null)return!1
return t.V.a(s[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){r=this.c
if(r==null)return!1
return t.V.a(r[b])!=null}else return this.cN(b)},
cN(a){var s=this.d
if(s==null)return!1
return this.al(s[this.ar(a)],a)>=0},
gE(a){var s=this.e
if(s==null)throw A.i(A.mG("No elements"))
return A.r(this).c.a(s.a)},
m(a,b){var s,r,q=this
A.r(q).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
return q.bF(s==null?q.b=A.lu():s,b)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
return q.bF(r==null?q.c=A.lu():r,b)}else return q.cE(b)},
cE(a){var s,r,q,p=this
A.r(p).c.a(a)
s=p.d
if(s==null)s=p.d=A.lu()
r=p.ar(a)
q=s[r]
if(q==null)s[r]=[p.bd(a)]
else{if(p.al(q,a)>=0)return!1
q.push(p.bd(a))}return!0},
bx(a,b){var s=this
if(typeof b=="string"&&b!=="__proto__")return s.bZ(s.b,b)
else if(typeof b=="number"&&(b&1073741823)===b)return s.bZ(s.c,b)
else return s.cZ(b)},
cZ(a){var s,r,q,p,o=this,n=o.d
if(n==null)return!1
s=o.ar(a)
r=n[s]
q=o.al(r,a)
if(q<0)return!1
p=r.splice(q,1)[0]
if(0===r.length)delete n[s]
o.c7(p)
return!0},
bF(a,b){A.r(this).c.a(b)
if(t.V.a(a[b])!=null)return!1
a[b]=this.bd(b)
return!0},
bZ(a,b){var s
if(a==null)return!1
s=t.V.a(a[b])
if(s==null)return!1
this.c7(s)
delete a[b]
return!0},
bH(){this.r=this.r+1&1073741823},
bd(a){var s,r=this,q=new A.eg(A.r(r).c.a(a))
if(r.e==null)r.e=r.f=q
else{s=r.f
s.toString
q.c=s
r.f=s.b=q}++r.a
r.bH()
return q},
c7(a){var s=this,r=a.c,q=a.b
if(r==null)s.e=q
else r.b=q
if(q==null)s.f=r
else q.c=r;--s.a
s.bH()},
ar(a){return J.aT(a)&1073741823},
al(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.M(a[r].a,b))return r
return-1},
$imo:1}
A.eg.prototype={}
A.aA.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c,q=s.a
if(s.b!==q.r)throw A.i(A.a4(q))
else if(r==null){s.d=null
return!1}else{s.d=s.$ti.i("1?").a(r.a)
s.c=r.b
return!0}},
$iG:1}
A.fj.prototype={
$2(a,b){this.a.q(0,this.b.a(a),this.c.a(b))},
$S:19}
A.fr.prototype={
$2(a,b){this.a.q(0,this.b.a(a),this.c.a(b))},
$S:19}
A.A.prototype={
gu(a){return new A.am(a,this.gn(a),A.aK(a).i("am<A.E>"))},
Z(a,b){return this.j(a,b)},
gJ(a){return this.gn(a)===0},
gS(a){return this.gn(a)!==0},
gE(a){if(this.gn(a)===0)throw A.i(A.dD())
return this.j(a,0)},
v(a,b){var s,r
A.aK(a).i("l(A.E)").a(b)
s=this.gn(a)
for(r=0;r<s;++r){if(b.$1(this.j(a,r)))return!0
if(s!==this.gn(a))throw A.i(A.a4(a))}return!1},
X(a,b){var s=A.aK(a)
return new A.u(a,s.i("l(A.E)").a(b),s.i("u<A.E>"))},
cs(a,b){return new A.bG(a,b.i("bG<0>"))},
ac(a,b,c){var s=A.aK(a)
return new A.C(a,s.A(c).i("1(A.E)").a(b),s.i("@<A.E>").A(c).i("C<1,2>"))},
V(a,b,c,d){var s,r,q
d.a(b)
A.aK(a).A(d).i("1(1,A.E)").a(c)
s=this.gn(a)
for(r=b,q=0;q<s;++q){r=c.$2(r,this.j(a,q))
if(s!==this.gn(a))throw A.i(A.a4(a))}return r},
dJ(a){var s,r=A.l8(A.aK(a).i("A.E"))
for(s=0;s<this.gn(a);++s)r.m(0,this.j(a,s))
return r},
m(a,b){var s
A.aK(a).i("A.E").a(b)
s=this.gn(a)
this.sn(a,s+1)
this.q(a,s,b)},
t(a){return A.l4(a,"[","]")},
$iv:1,
$id:1,
$iq:1}
A.I.prototype={
a1(a,b){var s,r,q,p=A.r(this)
p.i("~(I.K,I.V)").a(b)
for(s=this.gab(),s=s.gu(s),p=p.i("I.V");s.l();){r=s.gp()
q=this.j(0,r)
b.$2(r,q==null?p.a(q):q)}},
gdw(){return this.gab().ac(0,new A.ft(this),A.r(this).i("T<I.K,I.V>"))},
gn(a){var s=this.gab()
return s.gn(s)},
gJ(a){var s=this.gab()
return s.gJ(s)},
t(a){return A.la(this)},
$iK:1}
A.ft.prototype={
$1(a){var s=this.a,r=A.r(s)
r.i("I.K").a(a)
s=s.j(0,a)
if(s==null)s=r.i("I.V").a(s)
return new A.T(a,s,r.i("T<I.K,I.V>"))},
$S(){return A.r(this.a).i("T<I.K,I.V>(I.K)")}}
A.fu.prototype={
$2(a,b){var s,r=this.a
if(!r.a)this.b.a+=", "
r.a=!1
r=this.b
s=A.j(a)
r.a=(r.a+=s)+": "
s=A.j(b)
r.a+=s},
$S:20}
A.c2.prototype={}
A.d5.prototype={}
A.aX.prototype={
gJ(a){return this.gn(this)===0},
gS(a){return this.gn(this)!==0},
C(a,b){var s
for(s=J.E(A.r(this).i("d<1>").a(b));s.l();)this.m(0,s.gp())},
dG(a){var s,r,q
for(s=A.bb(a,a.r,A.r(a).c),r=s.$ti.c;s.l();){q=s.d
this.bx(0,q==null?r.a(q):q)}},
d7(a){var s
for(s=a.gu(a);s.l();)if(!this.h(0,s.gp()))return!1
return!0},
ac(a,b,c){var s=A.r(this)
return new A.b1(this,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("b1<1,2>"))},
t(a){return A.l4(this,"{","}")},
ag(a,b){var s
A.r(this).i("l(1)").a(b)
for(s=this.gu(this);s.l();)if(!b.$1(s.gp()))return!1
return!0},
v(a,b){var s
A.r(this).i("l(1)").a(b)
for(s=this.gu(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
$iv:1,
$id:1,
$iao:1}
A.cY.prototype={}
A.eo.prototype={
m(a,b){this.$ti.c.a(b)
return A.n3()},
bx(a,b){return A.n3()}}
A.cL.prototype={
h(a,b){return this.a.h(0,b)},
gn(a){return this.a.a},
gu(a){var s=this.a
return A.bb(s,s.r,A.r(s).c)}}
A.d6.prototype={}
A.ee.prototype={
j(a,b){var s,r=this.b
if(r==null)return this.c.j(0,b)
else if(typeof b!="string")return null
else{s=r[b]
return typeof s=="undefined"?this.cY(b):s}},
gn(a){return this.b==null?this.c.a:this.aU().length},
gJ(a){return this.gn(0)===0},
gab(){if(this.b==null){var s=this.c
return new A.aN(s,A.r(s).i("aN<1>"))}return new A.ef(this)},
a1(a,b){var s,r,q,p,o=this
t.cA.a(b)
if(o.b==null)return o.c.a1(0,b)
s=o.aU()
for(r=0;r<s.length;++r){q=s[r]
p=o.b[q]
if(typeof p=="undefined"){p=A.kn(o.a[q])
o.b[q]=p}b.$2(q,p)
if(s!==o.c)throw A.i(A.a4(o))}},
aU(){var s=t.R.a(this.c)
if(s==null)s=this.c=A.f(Object.keys(this.a),t.s)
return s},
cY(a){var s
if(!Object.prototype.hasOwnProperty.call(this.a,a))return null
s=A.kn(this.a[a])
return this.b[a]=s}}
A.ef.prototype={
gn(a){return this.a.gn(0)},
Z(a,b){var s=this.a
if(s.b==null)s=s.gab().Z(0,b)
else{s=s.aU()
if(!(b>=0&&b<s.length))return A.a(s,b)
s=s[b]}return s},
gu(a){var s=this.a
if(s.b==null){s=s.gab()
s=s.gu(s)}else{s=s.aU()
s=new J.bs(s,s.length,A.x(s).i("bs<1>"))}return s}}
A.dv.prototype={}
A.dx.prototype={}
A.cp.prototype={
t(a){var s=A.dA(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+s}}
A.dI.prototype={
t(a){return"Cyclic error in JSON stringify"}}
A.fn.prototype={
aG(a,b){var s=A.qY(a,this.gdu().a)
return s},
a9(a,b){var s=A.q8(a,this.gdv().b,null)
return s},
gdv(){return B.Q},
gdu(){return B.P}}
A.fp.prototype={}
A.fo.prototype={}
A.k9.prototype={
cu(a){var s,r,q,p,o,n,m=a.length
for(s=this.c,r=0,q=0;q<m;++q){p=a.charCodeAt(q)
if(p>92){if(p>=55296){o=p&64512
if(o===55296){n=q+1
n=!(n<m&&(a.charCodeAt(n)&64512)===56320)}else n=!1
if(!n)if(o===56320){o=q-1
o=!(o>=0&&(a.charCodeAt(o)&64512)===55296)}else o=!1
else o=!0
if(o){if(q>r)s.a+=B.a.L(a,r,q)
r=q+1
o=A.a1(92)
s.a+=o
o=A.a1(117)
s.a+=o
o=A.a1(100)
s.a+=o
o=p>>>8&15
o=A.a1(o<10?48+o:87+o)
s.a+=o
o=p>>>4&15
o=A.a1(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a1(o<10?48+o:87+o)
s.a+=o}}continue}if(p<32){if(q>r)s.a+=B.a.L(a,r,q)
r=q+1
o=A.a1(92)
s.a+=o
switch(p){case 8:o=A.a1(98)
s.a+=o
break
case 9:o=A.a1(116)
s.a+=o
break
case 10:o=A.a1(110)
s.a+=o
break
case 12:o=A.a1(102)
s.a+=o
break
case 13:o=A.a1(114)
s.a+=o
break
default:o=A.a1(117)
s.a+=o
o=A.a1(48)
s.a=(s.a+=o)+o
o=p>>>4&15
o=A.a1(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a1(o<10?48+o:87+o)
s.a+=o
break}}else if(p===34||p===92){if(q>r)s.a+=B.a.L(a,r,q)
r=q+1
o=A.a1(92)
s.a+=o
o=A.a1(p)
s.a+=o}}if(r===0)s.a+=a
else if(r<m)s.a+=B.a.L(a,r,m)},
bc(a){var s,r,q,p
for(s=this.a,r=s.length,q=0;q<r;++q){p=s[q]
if(a==null?p==null:a===p)throw A.i(new A.dI(a,null))}B.b.m(s,a)},
b8(a){var s,r,q,p,o=this
if(o.ct(a))return
o.bc(a)
try{s=o.b.$1(a)
if(!o.ct(s)){q=A.mm(a,null,o.gbT())
throw A.i(q)}q=o.a
if(0>=q.length)return A.a(q,-1)
q.pop()}catch(p){r=A.be(p)
q=A.mm(a,r,o.gbT())
throw A.i(q)}},
ct(a){var s,r,q=this
if(typeof a=="number"){if(!isFinite(a))return!1
q.c.a+=B.c.t(a)
return!0}else if(a===!0){q.c.a+="true"
return!0}else if(a===!1){q.c.a+="false"
return!0}else if(a==null){q.c.a+="null"
return!0}else if(typeof a=="string"){s=q.c
s.a+='"'
q.cu(a)
s.a+='"'
return!0}else if(t.j.b(a)){q.bc(a)
q.dM(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return!0}else if(t.f.b(a)){q.bc(a)
r=q.dN(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return r}else return!1},
dM(a){var s,r,q=this.c
q.a+="["
s=J.V(a)
if(s.gS(a)){this.b8(s.j(a,0))
for(r=1;r<s.gn(a);++r){q.a+=","
this.b8(s.j(a,r))}}q.a+="]"},
dN(a){var s,r,q,p,o,n,m=this,l={}
if(a.gJ(a)){m.c.a+="{}"
return!0}s=a.gn(a)*2
r=A.aw(s,null,!1,t.X)
q=l.a=0
l.b=!0
a.a1(0,new A.ka(l,r))
if(!l.b)return!1
p=m.c
p.a+="{"
for(o='"';q<s;q+=2,o=',"'){p.a+=o
m.cu(A.h(r[q]))
p.a+='":'
n=q+1
if(!(n<s))return A.a(r,n)
m.b8(r[n])}p.a+="}"
return!0}}
A.ka.prototype={
$2(a,b){var s,r
if(typeof a!="string")this.a.b=!1
s=this.b
r=this.a
B.b.q(s,r.a++,a)
B.b.q(s,r.a++,b)},
$S:20}
A.k8.prototype={
gbT(){var s=this.c.a
return s.charCodeAt(0)==0?s:s}}
A.dy.prototype={
$0(){var s=this
return A.aZ(A.bT("("+s.a+", "+s.b+", "+s.c+", "+s.d+", "+s.e+", "+s.f+", "+s.r+", "+s.w+")",null))},
$S:28}
A.ac.prototype={
ae(a){var s=1000,r=B.d.aj(a,s),q=B.d.a_(a-r,s),p=this.b+r,o=B.d.aj(p,s),n=this.c
return new A.ac(A.oF(this.a+B.d.a_(p-o,s)+q,o,n),o,n)},
cg(a){return A.mg(0,this.b-a.b,this.a-a.a)},
ai(a,b){if(b==null)return!1
return b instanceof A.ac&&this.a===b.a&&this.b===b.b&&this.c===b.c},
gM(a){return A.mp(this.a,this.b,B.i,B.i)},
a5(a){var s=this.a,r=a.a
if(s>=r)s=s===r&&this.b<a.b
else s=!0
return s},
Y(a){var s=this.a,r=a.a
if(s<=r)s=s===r&&this.b>a.b
else s=!0
return s},
P(a,b){var s
t.dy.a(b)
s=B.d.P(this.a,b.a)
if(s!==0)return s
return B.d.P(this.b,b.b)},
cr(){var s=this
if(s.c)return s
return new A.ac(s.a,s.b,!0)},
t(a){var s=this,r=A.oE(A.a9(s)),q=A.dz(A.ay(s)),p=A.dz(A.ax(s)),o=A.dz(A.oZ(s)),n=A.dz(A.p0(s)),m=A.dz(A.p1(s)),l=A.mf(A.p_(s)),k=s.b,j=k===0?"":A.mf(k)
k=r+"-"+q
if(s.c)return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j+"Z"
else return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j},
$iau:1}
A.ar.prototype={
ai(a,b){if(b==null)return!1
return b instanceof A.ar&&this.a===b.a},
gM(a){return B.d.gM(this.a)},
P(a,b){return B.d.P(this.a,t.w.a(b).a)},
t(a){var s,r,q,p,o,n=this.a,m=B.d.a_(n,36e8),l=n%36e8
if(n<0){m=0-m
n=0-l
s="-"}else{n=l
s=""}r=B.d.a_(n,6e7)
n%=6e7
q=r<10?"0":""
p=B.d.a_(n,1e6)
o=p<10?"0":""
return s+m+":"+q+r+":"+o+p+"."+B.a.b3(B.d.t(n%1e6),6,"0")},
$iau:1}
A.Q.prototype={
gaP(){return A.oY(this)}}
A.dp.prototype={
t(a){var s=this.a
if(s!=null)return"Assertion failed: "+A.dA(s)
return"Assertion failed"}}
A.b7.prototype={}
A.aU.prototype={
gbg(){return"Invalid argument"+(!this.a?"(s)":"")},
gbf(){return""},
t(a){var s=this,r=s.c,q=r==null?"":" ("+r+")",p=s.d,o=p==null?"":": "+p,n=s.gbg()+q+o
if(!s.a)return n
return n+s.gbf()+": "+A.dA(s.gbs())},
gbs(){return this.b},
gaI(){return this.c}}
A.cE.prototype={
gbs(){return A.J(this.b)},
gbg(){return"RangeError"},
gbf(){var s,r=this.e,q=this.f
if(r==null)s=q!=null?": Not less than or equal to "+A.j(q):""
else if(q==null)s=": Not greater than or equal to "+A.j(r)
else if(q>r)s=": Not in inclusive range "+A.j(r)+".."+A.j(q)
else s=q<r?": Valid value range is empty":": Only valid value is "+A.j(r)
return s}}
A.dB.prototype={
gbs(){return A.aj(this.b)},
gbg(){return"RangeError"},
gbf(){if(A.aj(this.b)<0)return": index must not be negative"
var s=this.f
if(s===0)return": no indices are valid"
return": index should be less than "+s},
gn(a){return this.f}}
A.cM.prototype={
t(a){return"Unsupported operation: "+this.a}}
A.e4.prototype={
t(a){return"UnimplementedError: "+this.a}}
A.c0.prototype={
t(a){return"Bad state: "+this.a}}
A.dw.prototype={
t(a){var s=this.a
if(s==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.dA(s)+"."}}
A.dS.prototype={
t(a){return"Out of Memory"},
gaP(){return null},
$iQ:1}
A.cJ.prototype={
t(a){return"Stack Overflow"},
gaP(){return null},
$iQ:1}
A.jW.prototype={
t(a){return"Exception: "+this.a}}
A.fe.prototype={
t(a){var s=this.a,r=""!==s?"FormatException: "+s:"FormatException",q=this.b
if(typeof q=="string"){if(q.length>78)q=B.a.L(q,0,75)+"..."
return r+"\n"+q}else return r}}
A.d.prototype={
ac(a,b,c){var s=A.r(this)
return A.lb(this,s.A(c).i("1(d.E)").a(b),s.i("d.E"),c)},
X(a,b){var s=A.r(this)
return new A.u(this,s.i("l(d.E)").a(b),s.i("u<d.E>"))},
h(a,b){var s
for(s=this.gu(this);s.l();)if(J.M(s.gp(),b))return!0
return!1},
V(a,b,c,d){var s,r
d.a(b)
A.r(this).A(d).i("1(1,d.E)").a(c)
for(s=this.gu(this),r=b;s.l();)r=c.$2(r,s.gp())
return r},
I(a,b){var s,r,q=this.gu(this)
if(!q.l())return""
s=J.p(q.gp())
if(!q.l())return s
if(b.length===0){r=s
do r+=J.p(q.gp())
while(q.l())}else{r=s
do r=r+b+J.p(q.gp())
while(q.l())}return r.charCodeAt(0)==0?r:r},
v(a,b){var s
A.r(this).i("l(d.E)").a(b)
for(s=this.gu(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
gn(a){var s,r=this.gu(this)
for(s=0;r.l();)++s
return s},
gJ(a){return!this.gu(this).l()},
gE(a){var s=this.gu(this)
if(!s.l())throw A.i(A.dD())
return s.gp()},
Z(a,b){var s,r
A.cF(b,"index")
s=this.gu(this)
for(r=b;s.l();){if(r===0)return s.gp();--r}throw A.i(A.fk(b,b-r,this,null,"index"))},
t(a){return A.oQ(this,"(",")")}}
A.T.prototype={
t(a){return"MapEntry("+A.j(this.a)+": "+A.j(this.b)+")"}}
A.ad.prototype={
gM(a){return A.k.prototype.gM.call(this,0)},
t(a){return"null"}}
A.k.prototype={$ik:1,
ai(a,b){return this===b},
gM(a){return A.cy(this)},
t(a){return"Instance of '"+A.dU(this)+"'"},
gT(a){return A.rJ(this)},
toString(){return this.t(this)}}
A.em.prototype={
t(a){return""},
$iae:1}
A.e1.prototype={
gbp(){var s,r=this.b
if(r==null)r=$.dV.$0()
s=r-this.a
if($.kS()===1000)return s
return B.d.a_(s,1000)},
bB(){var s=this,r=s.b
if(r!=null){s.a=s.a+($.dV.$0()-r)
s.b=null}}}
A.dZ.prototype={
gp(){return this.d},
l(){var s,r,q,p=this,o=p.b=p.c,n=p.a,m=n.length
if(o===m){p.d=-1
return!1}if(!(o<m))return A.a(n,o)
s=n.charCodeAt(o)
r=o+1
if((s&64512)===55296&&r<m){if(!(r<m))return A.a(n,r)
q=n.charCodeAt(r)
if((q&64512)===56320){p.c=r+1
p.d=65536+((s&1023)<<10)+(q&1023)
return!0}}p.c=r
p.d=s
return!0},
$iG:1}
A.bC.prototype={
gn(a){return this.a.length},
t(a){var s=this.a
return s.charCodeAt(0)==0?s:s},
$ipX:1}
A.fi.prototype={
$2(a,b){var s=t.g
this.a.b7(new A.fg(s.a(a)),new A.fh(s.a(b)),t.X)},
$S:31}
A.fg.prototype={
$1(a){var s=this.a
s.call(s,a)
return a},
$S:36}
A.fh.prototype={
$2(a,b){var s,r,q,p
A.aY(a)
t.l.a(b)
s=t.g.a(v.G.Error)
r=A.rw(s,["Dart exception thrown from converted Future. Use the properties 'error' to fetch the boxed error and 'stack' to recover the stack trace."],t.m)
if(t.aX.b(a))A.aZ("Attempting to box non-Dart object.")
q={}
q[$.nW()]=a
r.error=q
r.stack=b.t(0)
p=this.a
p.call(p,r)
return r},
$S:37}
A.kP.prototype={
$1(a){return B.a.h(A.h(a),this.a)},
$S:0}
A.fJ.prototype={
t(a){return"\u062a\u0639\u0630\u0631 \u0642\u0631\u0627\u0621\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062d\u0645\u0644\u0629 \u062d\u0627\u0644\u064a\u0627\u064b. \u062d\u0627\u0648\u0644 \u062a\u0627\u0646\u064a \u0628\u0639\u062f \u0634\u0648\u064a\u0629."}}
A.fE.prototype={
$1(a){return t.p.a(a).dy!=null},
$S:1}
A.fD.prototype={
$1(a){t.ck.a(a)
return A.j(a.j(0,"barcode"))+"\x01"+A.j(a.j(0,"name"))},
$S:45}
A.iE.prototype={
$1(a){return B.a.k(t.p.a(a).a).toLowerCase()===this.a},
$S:1}
A.iF.prototype={
$1(a){return A.y(t.p.a(a).b)===this.a},
$S:1}
A.iG.prototype={
$1(a){return A.y(t.p.a(a).ax)===this.a},
$S:1}
A.iH.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.iI.prototype={
$2(a,b){var s=t.bg
s.a(a)
return B.d.P(s.a(b).b,a.b)},
$S:51}
A.iJ.prototype={
$1(a){t.p.a(a)
return a.gO()&&!a.ga6()&&this.a.c>=a.gU()},
$S:1}
A.iK.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.iD.prototype={
$1(a){t.G.a(a)
return a.aE(a.c*this.a.a)},
$S:8}
A.hn.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.ho.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.hp.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return A.io(s,a)&&A.az(s,a.c,a,this.b,this.c,!1)},
$S:1}
A.hq.prototype={
$2(a,b){return A.aJ(a)+A.aJ(b)},
$S:21}
A.hr.prototype={
$1(a){t.G.a(a)
return a.aE(a.c*this.a.a)},
$S:8}
A.iC.prototype={
$2$generalAcceptedLines(a,b){var s=this
t.L.a(a)
return A.pj(s.c,s.d,s.b,t.g5.a(b),a,s.a,s.e)},
$1(a){return this.$2$generalAcceptedLines(a,null)},
$S:73}
A.iy.prototype={
$1(a){var s
t.bz.a(a)
s=this.a.a
return s<=0?a:A.po(a,!0,s)},
$S:77}
A.iB.prototype={
$1(a){var s=this.b.$1(t.bz.a(a)),r=this.a
if(A.lk(s)>A.lk(r.b))r.b=s},
$S:80}
A.iz.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.iA.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.iY.prototype={
$1(a){var s
if(!a.ga6())s=a.gO()||a.e==="by_spend"
else s=!1
return s},
$S:1}
A.iW.prototype={
$1(a){var s
t.p.a(a)
s=!1
if(this.a.$1(a))if(A.bz(a))s=!(a.fx==null&&a.fr===!1&&a.gah())
return s},
$S:1}
A.iX.prototype={
$1(a){var s,r
t.O.a(a)
if(a.d){s=this.a
r=this.b
s=A.az(a,s.c,s,null,r,!1)&&B.b.v(this.c,new A.iV(a,r))}else s=!1
return s},
$S:7}
A.iV.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return a.fx!=null?A.ll(s,a,this.b):A.bA(s,a)},
$S:1}
A.iu.prototype={
$1(a){t.p.a(a)
return A.az(this.a,a.c,a,null,this.b,!1)},
$S:1}
A.iQ.prototype={
$1(a){var s
t.O.a(a)
if(this.a.h(0,A.mA(a))){s=this.b
s=!A.bA(a,s)&&A.az(a,s.c,s,null,this.c,!1)}else s=!1
return s},
$S:7}
A.iL.prototype={
$2(a,b){var s,r
A.aJ(a)
t.E.a(b)
s=A.lh(b)
r=b.b
return a+s*(r>0?r:1)},
$S:22}
A.ip.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iq.prototype={
$1(a){return A.di(this.a,A.h(a))},
$S:0}
A.ir.prototype={
$1(a){var s=A.y(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.iZ.prototype={
$2(a,b){return A.aJ(a)+t.O.a(b).gbu()},
$S:13}
A.j_.prototype={
$1(a){return A.io(this.a,t.p.a(a))},
$S:1}
A.ia.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.ib.prototype={
$1(a){return A.io(this.a,t.p.a(a))},
$S:1}
A.i7.prototype={
$2(a,b){var s
A.aj(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:9}
A.i8.prototype={
$2(a,b){var s=t.E
s.a(a)
return B.c.P(A.lh(s.a(b)),A.lh(a))},
$S:33}
A.i9.prototype={
$1(a){t.G.a(a)
return a.aE(a.c*this.a)},
$S:8}
A.hd.prototype={
$0(){var s,r=this,q=$.h6
$.h6=r.a
try{s=A.pi(r.e,r.f,r.c,r.d,r.b,r.r)
return s}finally{$.h6=q}},
$S:34}
A.he.prototype={
$0(){return A.f([],t.n)},
$S:35}
A.hf.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.hg.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.hh.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.hi.prototype={
$2(a,b){var s,r=t.p
r.a(a)
r.a(b)
s=B.c.P(b.gU(),a.gU())
return s!==0?s:A.mz(a,b)},
$S:6}
A.hj.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.hk.prototype={
$1(a){t.G.a(a)
return a.aE(a.c*this.a.a)},
$S:8}
A.hl.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.d.P(s.a(b).d,a.d)},
$S:6}
A.hm.prototype={
$1(a){t.G.a(a)
return a.aE(a.c*this.a.a)},
$S:8}
A.ha.prototype={
$1(a){return A.y(A.h(a))},
$S:4}
A.hb.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hc.prototype={
$1(a){return!B.A.h(0,A.h(a))},
$S:0}
A.h7.prototype={
$1(a){return A.y(A.h(a))},
$S:4}
A.h8.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h9.prototype={
$1(a){A.h(a)
return(a==="\u0627\u0643\u0633"||a==="axe")&&!B.a.h(a,"\u0643\u0633\u0628")},
$S:0}
A.is.prototype={
$1(a){return B.a.h(this.a,A.y(A.h(a)))},
$S:0}
A.it.prototype={
$1(a){return B.a.h(this.a,A.y(A.h(a)))},
$S:0}
A.h1.prototype={
$1(a){return B.a.k(A.h(a))},
$S:4}
A.h2.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h3.prototype={
$1(a){return A.di(this.a,A.h(a))},
$S:0}
A.iv.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iw.prototype={
$1(a){return A.di(this.a,A.h(a))},
$S:0}
A.ix.prototype={
$1(a){var s=A.y(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.ic.prototype={
$1(a){return t.p.a(a).gah()},
$S:1}
A.id.prototype={
$0(){return this.a.a},
$S:23}
A.ie.prototype={
$1(a){t.b_.a(a)
return B.a.k(a.b)===B.b.gaO(this.a)&&A.l0(a.a,this.b.a,!1,null)},
$S:38}
A.ig.prototype={
$1(a){var s,r
A.h(a)
s=this.a
s=s==null?null:s.a
if(s==null)s=this.b.a
r=B.a.B(a,"name:")?B.a.H(a,5):null
if(r==null)r=this.c.j(0,a)
return A.ow(s,r==null?"":r)},
$S:0}
A.ij.prototype={
$1(a){var s=B.a.B(a,"name:")?B.a.H(a,5):null,r=s==null,q=r?this.a.j(0,a):s
if(q==null)q=""
return new A.N(q,0,1,!0,r?a:"",null,0,0,"","","")},
$S:39}
A.ik.prototype={
$1(a){return this.a.aJ(a,new A.il(this.b,a,this.c))},
$S:40}
A.il.prototype={
$0(){var s,r,q,p,o,n=this.a.j(0,this.b)
if(n==null)return B.k
s=n.e.length!==0?n.cc(""):n
r=A.H(t.N)
for(q=this.c,p=0;p<q.length;++p)if(A.bA(s,q[p])){if(!(p<q.length))return A.a(q,p)
o=q[p].a
r.m(0,o.length!==0?o:"rule_"+p)}return r},
$S:41}
A.ii.prototype={
$2(a,b){var s,r,q,p,o,n=a.af(!0)
for(s=this.a,r=J.E(s.a),q=this.b;r.l();){p=r.gp()
o=p.c
if(A.az(n,o,p,q,s.a,!0)&&!A.az(b,o,p,q,s.a,!0))return!0}return!1},
$S:42}
A.ih.prototype={
$1(a){return A.bA(this.a,t.p.a(a))},
$S:1}
A.iS.prototype={
$1(a){return B.a.k(t.p.a(a).a)===this.a},
$S:1}
A.iT.prototype={
$1(a){var s
t.p.a(a)
if(!A.bA(this.a,a)){s=this.b
s=s.length!==0&&B.b.v(a.Q,new A.iR(s))}else s=!0
return s},
$S:1}
A.iR.prototype={
$1(a){return A.rL(this.a,A.h(a))},
$S:0}
A.i5.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.i6.prototype={
$1(a){return B.a.h(" "+this.a+" "," "+A.h(a)+" ")},
$S:0}
A.iM.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.iO.prototype={
$1(a){return B.b.v(this.a,new A.iP(A.h(a)))},
$S:0}
A.iP.prototype={
$1(a){return B.a.h(" "+A.h(a)+" "," "+this.a+" ")},
$S:0}
A.iN.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hZ.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.ht.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(a.gO()||a.e==="by_spend")if(A.lg(a)){s=a.fx!=null?r.d:null
s=A.az(r.b,a.c,a,r.c,s,!1)}return s},
$S:1}
A.hu.prototype={
$1(a){return A.di(this.a,A.h(a))},
$S:0}
A.hv.prototype={
$1(a){return A.y(A.h(a))===A.y(this.a.a)},
$S:0}
A.hC.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(!a.ga6())if(a.gO()||a.e==="by_spend")if(a.fx!=null)s=A.ll(r.b,a,r.c)
else s=a.gao()>0&&A.bz(a)&&!A.le(r.b,a)
return s},
$S:1}
A.hD.prototype={
$1(a){return A.y(A.h(a))===this.a},
$S:0}
A.hE.prototype={
$1(a){return A.di(this.a,A.h(a))},
$S:0}
A.hF.prototype={
$1(a){A.h(a)
return this.a.h(0,a)||B.a.h(this.b,a)},
$S:0}
A.hG.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(a,"\u0643\u0644\u0648\u0633")},
$S:0}
A.hH.prototype={
$1(a){A.h(a)
return B.a.h(A.y(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f")||B.a.h(A.y(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")||B.a.h(A.y(a),"nescafe gold")},
$S:0}
A.hI.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.j.h(0,a)},
$S:0}
A.hJ.prototype={
$1(a){return!B.B.h(0,A.h(a))},
$S:0}
A.hw.prototype={
$1(a){return this.a.a.h(0,A.h(a))},
$S:0}
A.hx.prototype={
$1(a){return B.b.h(this.a,A.h(a))},
$S:0}
A.hy.prototype={
$1(a){var s=A.y(A.h(a))
return this.a.h(0,s)||B.a.h(this.b,s)},
$S:0}
A.hz.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.hA.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.hB.prototype={
$1(a){var s
A.h(a)
s=this.a
if(B.b.h(s,a)||B.a.h(this.b,a))return!0
return B.b.v(s,new A.hs(a,this.c))},
$S:0}
A.hs.prototype={
$1(a){return A.pf(A.h(a),this.a,this.b)},
$S:0}
A.i0.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.j.h(0,a)},
$S:0}
A.i1.prototype={
$1(a){return!B.B.h(0,A.h(a))},
$S:0}
A.hL.prototype={
$1(a){return A.j(a.K(1))+" "+A.j(a.K(2))},
$S:2}
A.hM.prototype={
$1(a){return A.j(a.K(1))+" "+A.j(a.K(2))},
$S:2}
A.hN.prototype={
$1(a){return A.j(a.K(1))+"\u062f\u0631\u0647"+A.j(a.K(2))},
$S:2}
A.hR.prototype={
$1(a){return A.j(a.K(1))+"\u0627\u0643\u0633 "+A.j(a.K(2))},
$S:2}
A.hS.prototype={
$1(a){return A.j(a.K(1))+A.j(a.K(2))+" \u0627\u0643\u0633"+A.j(a.K(3))},
$S:2}
A.hT.prototype={
$1(a){return A.j(a.K(1))+"\u0627\u0643\u0633 "+A.j(a.K(2))},
$S:2}
A.hU.prototype={
$1(a){return A.j(a.K(1))+"\u0631\u0632 "+A.j(a.K(2))},
$S:2}
A.hV.prototype={
$1(a){return"\u0631\u0632"},
$S:2}
A.hW.prototype={
$1(a){return A.j(a.K(1))+"\u0633\u0628\u064a\u062f "+A.j(a.K(2))},
$S:2}
A.hX.prototype={
$1(a){return A.j(a.K(1))+" \u0643\u062c\u0645"},
$S:2}
A.hY.prototype={
$1(a){return A.j(a.K(1))+" \u062c\u0645"},
$S:2}
A.hO.prototype={
$1(a){return A.j(a.K(1))+" \u0645\u0644"},
$S:2}
A.hP.prototype={
$1(a){return A.j(a.K(1))+" \u0644\u062a\u0631"},
$S:2}
A.hQ.prototype={
$1(a){return A.j(a.K(1))+" \u0627\u0633\u0628\u0631\u0627\u064a"},
$S:2}
A.h5.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.iU.prototype={
$2(a,b){A.aJ(a)
t.G.a(b)
return a+b.d*b.c},
$S:24}
A.im.prototype={
$1(a){return A.aj(a)>1},
$S:14}
A.i3.prototype={
$1(a){return B.a.k(A.h(a))},
$S:4}
A.i4.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.F.prototype={}
A.cB.prototype={
cJ(){this.b=!1
this.a.av(0)},
cW(a,b,c){var s,r,q,p,o
t.L.a(b)
t.gP.a(c)
s=this.a.aJ(a,new A.fK())
for(r=J.ab(s),q=r.gu(s);q.l();){p=q.gp()
if(p.cw(b)){++this.c
r=A.o(p.b,t.E)
return r}}++this.d
o=c.$0()
q=A.o(b,t.p)
p=A.o(o,t.E)
r.m(s,new A.bK(q,p))
return o}}
A.fL.prototype={
$0(){var s=this.a.$0(),r=t.fO.a(this.b.gcI()),q=s.$ti,p=$.R,o=new A.aa(p,q)
if(p!==B.e)r=p.b4(r,t.z)
s.aS(new A.b9(o,8,r,null,q.i("b9<1,1>")))
return o},
$S(){return this.c.i("aL<0>()")}}
A.fK.prototype={
$0(){return A.f([],t.fs)},
$S:46}
A.bK.prototype={
cw(a){var s,r,q
t.L.a(a)
s=J.V(a)
r=this.a
if(s.gn(a)!==r.length)return!1
for(q=0;q<r.length;++q)if(r[q]!==s.j(a,q))return!1
return!0}}
A.j4.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.fn.a(a)
s=a.a+1
r=a.b
q=r.a
q=q.length!==0?q:"rule_"+s
if(r.gW()>0)p=" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.D(r.gW())+" \u062c.\u0645]"
else{o=r.ay
p=o>0?" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.D(o)+" \u062c.\u0645]":""}if(r.gO()){n=r.gU()>0?B.c.D(r.gU()):B.c.D(r.f)
o=r.w
m=o>0?" (\u0633\u0645\u0627\u062d\u064a\u0629 \u062e\u0635\u0645 "+B.c.D(o)+" \u062c.\u0645\u060c \u0623\u064a \u062a\u0642\u0628\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0635\u0627\u0641\u064a\u0629 "+n+" \u062c.\u0645 \u0623\u0648 \u0623\u0643\u062b\u0631)":""
if(r.ga6()&&r.y.length!==0)l="\u0634\u0631\u0627\u0621 \u0628\u0642\u064a\u0645\u0629 \u0625\u062c\u0645\u0627\u0644\u064a\u0629 ("+n+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u062a\u0634\u0645\u0644 \u0645\u0646\u062a\u062c\u0627\u062a ("+B.b.I(r.y," \u0648 ")+") \u0645\u0639\u0627\u064b \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+r.c+"]"
else{if(r.gdA()){o=r.r
o=o!=null&&o>r.f}else o=!1
k=""+n
j=r.c
if(o){o=r.r
o.toString
l="\u0625\u0646\u0641\u0627\u0642 \u0641\u064a \u0627\u0644\u0646\u0637\u0627\u0642 \u0645\u0646 ("+k+" \u062c.\u0645"+m+") \u062d\u062a\u0649 ("+B.c.D(o)+" \u062c.\u0645) \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}else l="\u0625\u0646\u0641\u0627\u0642 \u0628\u0642\u064a\u0645\u0629 ("+k+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}}else l="\u0634\u0631\u0627\u0621 ("+r.d+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 ["+r.c+"]"
return""+s+'. [\u0645\u0639\u0631\u0641 ID: "'+q+'"] "'+r.b+'" \u2794 \u0627\u0644\u0634\u0631\u0637: '+l+" \u2794 \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629: ["+r.ax+p+"] (\u0646\u0648\u0639: "+r.at+")"},
$S:47}
A.j5.prototype={
$1(a){var s,r
t.p.a(a)
s=a.b
r=!0
if(!B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627"))if(!B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a"))if(!B.a.h(s,"\u0643\u0644\u064a\u0631"))if(!B.a.h(s,"\u0623\u0643\u0633"))if(!B.a.h(s,"\u0627\u0643\u0633"))if(!B.a.h(s,"\u0631\u0648\u0644"))if(!B.a.h(s,"\u0627\u0633\u0628\u0631\u0627\u064a")){s=a.c
s=B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")||B.a.h(s,"\u0643\u0644\u064a\u0631")||B.a.h(s,"\u0623\u0643\u0633")||B.a.h(s,"\u0627\u0643\u0633")}else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
return s},
$S:1}
A.j6.prototype={
$1(a){var s,r,q,p,o,n,m="branchCode",l="receiptPattern",k="headerKeywords"
t.dj.a(a)
s=a.gbv()
r=a.F(m).length!==0?'\u0643\u0648\u062f: "'+a.F(m)+'", ':""
q=a.F("city").length!==0?'\u0627\u0644\u0645\u062f\u064a\u0646\u0629: "'+a.F("city")+'", ':""
p=a.F("address").length!==0?'\u0627\u0644\u0639\u0646\u0648\u0627\u0646: "'+a.F("address")+'", ':""
if(s!=null)o=s.F("storeId").length!==0||s.F(l).length!==0||A.bo(s.a.j(0,k)).length!==0
else o=!1
n=o?'Store ID: "'+s.F("storeId")+'", \u0646\u0633\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f: "'+s.F(l)+'", \u0646\u0633\u0642 \u0627\u0644\u0640 POS: "'+s.F("posNumberPattern")+'", \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0636\u0631\u064a\u0628\u064a: "'+s.F("taxNumber")+'", \u0627\u0644\u0647\u0627\u062a\u0641: "'+s.F("hotline")+'", \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0631\u0623\u0633: '+B.b.I(A.bo(s.a.j(0,k)),"/"):""
return'  * \u0641\u0631\u0639 "'+a.F("branchName")+'" ('+a.F("retailChainName")+"): ["+r+q+p+n+"]"},
$S:48}
A.j7.prototype={
$1(a){return B.a.k(A.h(a))},
$S:4}
A.j8.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.N.prototype={
gam(){return new A.bm(this.cX(),t.el)},
cX(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k
return function $async$gam(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:k=s.f
if(k==null)k=s.b
k=A.l9([k,s.b],t.i)
k=A.bb(k,k.r,k.$ti.c)
o=k.$ti.c
case 3:if(!k.l()){r=4
break}n=k.d
if(n==null)n=o.a(n)
if(n<=0){r=3
break}m=B.c.cq(n,2).split(".")
n=m.length
if(0>=n){A.a(m,0)
r=1
break}l=m[0]
if(1>=n){A.a(m,1)
r=1
break}r=5
return a.b=new A.aR(l,m[1]),1
case 5:r=3
break
case 4:case 1:return 0
case 2:return a.c=p.at(-1),3}}}},
gcz(){var s,r,q,p,o,n,m,l=B.a.k(this.e),k=$.nG().G(l)
if(k==null){s=$.nH()
return s.b.test(l)?this.c3(l):null}s=k.b
if(1>=s.length)return A.a(s,1)
r=s[1]
r.toString
for(q=this.gam(),p=q.$ti,q=new A.aC(q.a(),p.i("aC<1>")),p=p.c;q.l();){o=q.b
if(o==null)o=p.a(o)
n=o.a
m=o.b
if(2>=s.length)return A.a(s,2)
if(s[2]===m&&B.a.aa(r,n))return B.a.L(r,0,r.length-n.length)}return null},
c3(a){var s,r,q,p,o
for(s=this.gam(),r=s.$ti,s=new A.aC(s.a(),r.i("aC<1>")),r=r.c,q=a.length;s.l();){p=s.b
if(p==null)p=r.a(p)
o=p.a
if(p.b==="00"&&q>o.length&&B.a.aa(a,o))return B.a.L(a,0,q-o.length)}return null},
gdF(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=null,c=$.nF().G(B.a.k(A.bt(e.a)))
if(c==null)return d
s=c.b
r=s.length
if(1>=r)return A.a(s,1)
q=s[1]
q.toString
if(2>=r)return A.a(s,2)
p=s[2]
p.toString
if(3>=r)return A.a(s,3)
o=s[3]
n=A.ds(q)
m=n+2>17
if(o!=null){if(m){if(!e.gam().h(0,new A.aR(p,o)))l=o==="00"&&A.rE(p)>=e.b
else l=!0
return l?new A.bc(q,""):d}for(s=e.gam(),r=s.$ti,s=new A.aC(s.a(),r.i("aC<1>")),r=r.c,k=p.length;s.l();){j=s.b
if(j==null)j=r.a(j)
i=j.a
if(o===j.b&&k>i.length&&B.a.aa(p,i))return new A.bc(q,B.a.L(p,0,k-i.length))}return d}if(m)return e.gam().h(0,new A.aR(p,"00"))?new A.bc(q,""):d
s=p.length
if(s>=4){h=e.c3(p)
if(h!=null)return new A.bc(q,h)}g=17-n-1
if(g>=2&&s>g){f=B.a.H(p,g)
if(e.gam().v(0,new A.fd(f)))return new A.bc(q,B.a.L(p,0,g))}return d},
gaX(){var s=this.b,r=this.c,q=s*r
if(q>0)return q
r=r>0?r:1
if(!(s>0)){q=this.f
s=q==null?0:q}return s*r},
gbu(){var s,r,q,p,o=this,n=o.c
n=n>0?n:1
s=o.gaX()
r=o.r
if(r<=0)return s
q=o.f
if(q!=null){p=o.b
p=q>p&&Math.abs(p+r-q)<1.5}else p=!1
if(p)return s
p=o.b
if(r>=p&&r<s)return B.c.au(s-r,0,1/0)
if(r<p)return B.c.au((p-r)*n,0,1/0)
return s},
aL(){var s,r,q,p=this,o=A.Y(t.N,t.z)
o.q(0,"name",p.a)
s=p.b
o.q(0,"price",s)
r=p.c
o.q(0,"quantity",r)
o.q(0,"isTargetCompany",p.d)
o.q(0,"barcode",p.e)
q=p.f
if(q!=null)o.q(0,"originalPrice",q)
o.q(0,"discountAmount",p.r)
o.q(0,"discountPercent",p.w)
o.q(0,"totalPrice",s*r)
o.q(0,"isUnitNormalized",!0)
s=p.x
if(s.length!==0)o.q(0,"barcodeSource",s)
s=p.y
if(s.length!==0)o.q(0,"barcodeRead",s)
s=p.z
if(s.length!==0)o.q(0,"nameRead",s)
return o},
aF(a,b,c,d,e,f){var s=this,r=e==null?s.a:e,q=d==null?s.d:d,p=a==null?s.e:a,o=c==null?s.x:c,n=b==null?s.y:b,m=f==null?s.z:f
return new A.N(r,s.b,s.c,q,p,s.f,s.r,s.w,o,n,m)},
af(a){var s=null
return this.aF(s,s,s,a,s,s)},
dg(a,b){var s=null
return this.aF(s,s,s,a,b,s)},
cc(a){var s=null
return this.aF(s,s,s,s,a,s)},
dm(a,b,c,d,e){return this.aF(a,null,b,c,d,e)},
dk(a,b,c,d){return this.aF(a,b,c,d,null,null)},
gaI(){return this.a},
gbm(){return this.e}}
A.fd.prototype={
$1(a){return B.a.B(t.fz.a(a).a,this.a)},
$S:49}
A.bS.prototype={
aL(){var s=this,r=J.a6(s.f,new A.eC(),t.b)
r=A.o(r,r.$ti.i("w.E"))
return A.bi(["isValid",s.a,"receiptNumber",s.b,"targetCompanyTotal",s.c,"receiptDate",s.d,"receiptTime",s.e,"extractedProducts",r,"storeChainDetected",s.r,"branchDetected",s.w,"isBranchMatched",s.x,"message",s.y,"unfulfilledConditions",s.z,"durationMs",s.Q,"durationSeconds",s.as,"kpiRating",s.at,"kpiColorHex",s.ax,"chancesEarned",s.ay,"matchedRuleId",s.ch,"matchedRuleIds",s.CW,"matchedRuleTitle",s.cx,"matchedRewardValue",s.cy,"matchedRewardAmount",s.db,"matchedRewardType",s.dx,"isHandwritten",s.dy,"isThermalPosReceipt",s.fr,"isTampered",s.fx,"isScreenCapture",s.fy,"fraudRiskScore",s.go,"fraudReasons",s.id,"storeId",s.k1,"posNumber",s.k2,"taxNumber",s.k3,"commercialReg",s.k4,"hotline",s.ok,"branchAddress",s.p1,"pipelineTierUsed",s.p2,"aiDurationMs",s.p3,"dartDurationMs",s.p4],t.N,t.z)},
N(a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=this
t.d7.a(b1)
s=t.bk
s.a(c5)
s.a(b8)
s=b0==null
r=s?a4.as:b0
q=b3==null?a4.a:b3
p=c4==null?a4.c:c4
o=c2==null?a4.d:c2
n=b1==null?a4.f:b1
m=c3==null?a4.r:c3
l=a6==null?a4.w:a6
k=b2==null?a4.x:b2
j=c0==null?a4.y:c0
i=c5==null?a4.z:c5
h=a9==null?a4.Q:a9
g=!s?A.lW(r):a4.at
s=!s?A.lV(r):a4.ax
f=a7==null?a4.ay:a7
e=b7==null?a4.ch:b7
d=b8==null?a4.CW:b8
c=b9==null?a4.cx:b9
b=b6==null?a4.cy:b6
a=b4==null?a4.db:b4
a0=b5==null?a4.dx:b5
a1=c1==null?a4.p2:c1
a2=a5==null?a4.p3:a5
a3=a8==null?a4.p4:a8
return A.lU(a2,a4.p1,l,f,a4.k4,a3,h,r,n,a4.id,a4.go,a4.ok,k,a4.dy,a4.fy,a4.fx,a4.fr,q,s,g,a,a0,b,e,d,c,j,a1,a4.k2,o,a4.b,a4.e,m,a4.k1,p,a4.k3,i)},
ce(a,b,c,d){var s=null
return this.N(s,s,a,s,s,s,s,s,b,s,s,s,s,s,s,c,s,s,s,s,d)},
aw(a){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dr(a,b,c,d,e,f){var s=null
return this.N(s,s,s,s,s,s,s,s,s,a,s,b,c,d,e,s,s,s,s,f,s)},
dq(a,b,c,d,e){var s=null
return this.N(s,s,a,s,s,s,b,s,c,s,s,s,s,s,s,s,s,s,s,d,e)},
de(a,b){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,b,s)},
bo(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s)},
d9(a){var s=null
return this.N(s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dd(a,b){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,b,s,s,s,s,s)},
dn(a,b,c,d,e){var s=null
return this.N(s,a,s,s,s,s,s,b,c,s,s,s,s,s,s,d,s,s,e,s,s)},
di(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,c,s,s)},
cd(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,c)},
dc(a,b){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,s)},
df(a,b){var s=null
return this.N(s,s,s,s,s,s,s,a,b,s,s,s,s,s,s,s,s,s,s,s,s)},
d8(a){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dj(a,b,c){var s=null
return this.N(s,s,s,s,s,s,s,s,a,s,s,s,s,s,s,b,s,s,s,s,c)},
dt(a,b,c,d,e,f,g,h){var s=null
return this.N(s,s,s,s,s,s,s,s,a,b,c,d,e,s,f,g,s,s,s,s,h)},
ds(a,b,c,d,e,f,g,h){var s=null
return this.N(a,s,s,b,c,d,s,e,f,s,s,s,s,s,s,g,h,s,s,s,s)},
cf(a,b,c,d,e,f,g){var s=null
return this.N(a,s,s,b,c,d,s,s,e,s,s,s,s,s,s,f,g,s,s,s,s)},
da(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s)},
dl(a,b,c,d,e){var s=null
return this.N(a,s,s,b,c,d,s,s,s,s,s,s,s,s,s,s,e,s,s,s,s)},
dh(a,b){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s,s,b)}}
A.eu.prototype={
$1(a){return A.mh(A.ag(t.f.a(a),t.N,t.z),this.b,this.a)},
$S:50}
A.ev.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.ew.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.ex.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.ey.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.ez.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u064a\u062f\u0648\u064a\u0627\u064b")||B.a.h(a,"\u062e\u0637 \u0627\u0644\u064a\u062f")},
$S:0}
A.eA.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.eB.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eC.prototype={
$1(a){return t.O.a(a).aL()},
$S:52}
A.jd.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a")||B.a.h(a,"\u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629")||B.a.h(a,"\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629")},
$S:0}
A.je.prototype={
$1(a){return B.a.k(A.h(a))},
$S:4}
A.jf.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jq.prototype={
$1(a){var s,r
t.O.a(a)
s=a.a.toLowerCase()
if(B.a.h(s,"\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643")||B.a.h(s,"\u0645\u0627\u0644\u062a\u0649 \u0628\u0627\u0643"))r=B.a.h(s,"\u0634\u0648\u0643\u0648\u0644")||B.a.h(s,"\u0634\u0643\u0648\u0644")||B.a.h(s,"choc")
else r=!1
if(r&&a.d&&!this.a.h(0,B.a.k(a.e)))if(!B.b.v(B.Z,new A.jb(s)))return a.af(!1)
return a},
$S:10}
A.jb.prototype={
$1(a){return B.a.h(this.a,A.h(a))},
$S:0}
A.jx.prototype={
$1(a){var s
t.O.a(a)
s=a.a.toLowerCase()
if((B.a.h(s,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(s,"clorox"))&&a.d)return a.af(!1)
return a},
$S:10}
A.jy.prototype={
$1(a){var s,r,q,p,o,n,m,l
t.O.a(a)
s=a.a.toLowerCase()
r=A.e(u.i,!1,!1)
q=r.b.test(s)
p=B.a.h(s,"\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648")||B.a.h(s,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648")||B.a.h(s,"\u0627\u0648\u063a\u0644\u0648")||B.a.h(s,"seyidoglu")
o=B.a.h(s,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(s,"shoman")||B.a.h(s,"shouman")||q||p
n=B.a.h(s,"\u0647\u0627\u064a\u0646\u0632")||B.a.h(s,"heinz")||B.a.h(s,"\u0642\u0648\u062f\u064a")||B.a.h(s,"goody")||B.a.h(s,"\u0647\u0627\u0631\u0641\u0633\u062a")||B.a.h(s,"harvest")||B.a.h(s,"\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632")||B.a.h(s,"\u0643\u0646\u0648\u0631")||B.a.h(s,"\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627")||B.a.h(s,"\u0623\u0645\u0631\u064a\u0643\u0627\u0646\u0627")
m=!0
if(!B.a.h(s,"\u0634\u0648\u0634\u0629"))if(!B.a.h(s,"\u0634\u0648\u0634\u0647")){if(!B.a.h(s,"\u0641\u0634\u0627\u0631"))if(!B.a.h(s,"\u062d\u0628\u0648\u0628"))if(!B.a.h(s,"\u0639\u0637\u0627\u0631\u0629"))if(!B.a.h(s,"\u0639\u0637\u0627\u0631\u0647"))if(!B.a.h(s,"\u0628\u0647\u0627\u0631\u0627\u062a"))if(!B.a.h(s,"\u0628\u0630\u0648\u0631"))if(!B.a.h(s,"\u0641\u0644\u0641\u0644 \u0635"))if(!B.a.h(s,"\u0628\u0627\u0648\u062f\u0631"))if(!B.a.h(s,"\u0643\u0645\u0648\u0646"))if(!B.a.h(s,"\u0641\u0627\u0646\u064a\u0644\u064a\u0627"))if(!B.a.h(s,"\u062f\u0631\u064a\u0645"))if(!B.a.h(s,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629"))if(!B.a.h(s,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647"))if(!B.a.h(s,"\u0643\u0627\u0643\u0627\u0648"))r=B.a.h(s,"\u0630\u0631\u0629")&&!B.a.h(s,"\u0635\u0644\u0635\u0629")&&!B.a.h(s,"\u0643\u0627\u062a\u0634\u0628")&&!B.a.h(s,"\u0635\u0648\u0635")&&!B.a.h(s,"\u0645\u0631\u0628\u0649")&&!B.a.h(s,"\u0645\u0639\u062c\u0648\u0646")&&!B.a.h(s,"\u062e\u0644")&&!B.a.h(s,"\u0645\u0627\u064a\u0648\u0646\u064a\u0632")&&!B.a.h(s,"\u0637\u062d\u064a\u0646\u0629")&&!B.a.h(s,"\u062d\u0644\u0627\u0648\u0629")
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
m=r}l=B.a.h(s,"\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(s,"\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(s,"\u0627\u0644\u0633\u0627\u0639\u0629")||B.a.h(s,"\u0627\u0644\u0633\u0627\u0639\u0647")||B.a.h(s,"\u0631\u064a\u062d\u0627\u0646\u0629")||B.a.h(s,"\u0631\u064a\u062d\u0627\u0646\u0647")||B.a.h(s,"\u0627\u0631\u0632")||B.a.h(s,"\u0623\u0631\u0632")
if(n||m||l)return a.af(!1)
if(o)return a.af(!0)
return a},
$S:10}
A.jz.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.jA.prototype={
$0(){var s,r,q,p=this.a.c,o=A.f([],t.s)
for(p=this.b,s=p.length,r=0;r<p.length;p.length===s||(0,A.z)(p),++r){q=p[r]
if(B.a.k(q.b).length!==0)o.push(q.a)}p=A.m9(o)
return p},
$S:54}
A.jB.prototype={
$1(a){return t.E.a(a).a.gO()},
$S:55}
A.jC.prototype={
$2(a,b){var s
A.aj(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:9}
A.jD.prototype={
$2(a,b){var s
A.aj(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:9}
A.jg.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.jh.prototype={
$2(a,b){return A.aj(a)+A.cC(t.O.a(b))},
$S:56}
A.ji.prototype={
$1(a){var s,r,q,p,o
t.O.a(a)
s=B.a.k(a.e)
if(s.length!==0){r=A.pq(s,this.a.a)
if(r==null)return a
return a.dg(!0,A.pp(a.a,r))}if(!a.d){q=this.c
p=q.b
if(p===q){o=q.c.$0()
if(q.b!==q)A.aZ(new A.cq("Local '' has been assigned during initialization."))
q.b=o
q=o}else q=p
q=A.eT(a.a,this.b,!1,!1,q).length!==0}else q=!1
if(q)return a.af(!0)
return a},
$S:10}
A.jj.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.jk.prototype={
$2(a,b){A.aJ(a)
t.O.a(b)
return a+b.b*b.c},
$S:13}
A.jc.prototype={
$0(){var s,r,q=this,p=q.b
if(p.length===0)p=null
else{s=q.c
r=A.mI(A.mH(A.mL(q.a.b.b),p),s)
p=r==null?A.mI(A.mH(A.mM(q.d),p),s):r}return p},
$S:57}
A.jl.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jm.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jn.prototype={
$1(a){return B.a.k(A.h(a)).toLowerCase()},
$S:4}
A.jo.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jp.prototype={
$1(a){var s,r
A.h(a)
s=this.a
r=!0
if(!B.a.h(s,a))if(!B.a.h(a,s))if(!(B.a.h(s,"\u062c\u0645\u0644\u0629")&&B.a.h(a,"\u062c\u0645\u0644\u0629")))if(!(B.a.h(s,"\u0641\u062a\u062d")&&B.a.h(a,"\u0641\u062a\u062d")))if(!(B.a.h(s,"\u0643\u0627\u0631\u0641\u0648\u0631")&&B.a.h(a,"\u0643\u0627\u0631\u0641\u0648\u0631")))if(!(B.a.h(s,"\u0633\u0628\u064a\u0646\u0633")&&B.a.h(a,"\u0633\u0628\u064a\u0646\u0633")))if(!(B.a.h(s,"\u062e\u064a\u0631")&&B.a.h(a,"\u062e\u064a\u0631")))s=B.a.h(s,"\u0628\u064a\u062a")&&B.a.h(a,"\u0628\u064a\u062a")
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
return s},
$S:0}
A.jr.prototype={
$1(a){var s,r=A.h(a).toLowerCase(),q=!0
if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629"))if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0647 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647")){if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636"))if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647 \u0628\u0627\u0644\u0639\u0631\u0636"))s=B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")&&!B.a.h(r,"\u0623\u0642\u0644 \u0645\u0646")||B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f")
else s=q
else s=q
q=s}return!q},
$S:0}
A.js.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.jt.prototype={
$1(a){return t.p.a(a).gU()},
$S:58}
A.ju.prototype={
$2(a,b){var s
A.aJ(a)
A.aJ(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:21}
A.jv.prototype={
$1(a){return t.E.a(a).e},
$S:59}
A.jw.prototype={
$2(a,b){return A.aJ(a)+t.E.a(b).d},
$S:22}
A.jF.prototype={
$1(a){return a===B.c.aB(a)?B.d.t(B.c.D(a)):B.c.cq(a,2)},
$S:60}
A.jE.prototype={
$1(a){var s
A.h(a)
if(!(B.a.h(a,"\u0634\u0631\u0637 \u0639\u0631\u0636")||B.a.h(a,"\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0633\u062a\u0648\u0641\u0649")||B.a.h(a,"\u0642\u0637\u0639\u0629 \u0641\u0642\u0637")||B.a.h(a,"\u0642\u0637\u0639\u062a\u064a\u0646")||B.a.h(a,"\u0634\u0631\u0627\u0621 2")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")))s=!(this.a&&A.pM(a))
else s=!1
return s},
$S:0}
A.j9.prototype={
$2(a,b){A.aJ(a)
t.O.a(b)
return a+b.b*b.c},
$S:13}
A.ja.prototype={
$1(a){t.O.a(a)
return a.b>0&&a.c>0},
$S:7}
A.b0.prototype={
gaI(){return this.a},
gbm(){return this.b}}
A.bV.prototype={}
A.eS.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.f5.prototype={
$1(a){var s=t.e.a(a).b
if(0>=s.length)return A.a(s,0)
s=s[0]
s.toString
return B.a.B(s,this.a)},
$S:61}
A.eM.prototype={
$1(a){var s
A.h(a)
if(a!==this.a){s=this.b
s=A.f6(s,a)||A.fb(s,a)}else s=!1
return s},
$S:0}
A.eP.prototype={
$1(a){var s
A.h(a)
s=$.a_()
return!s.b.test(a)},
$S:0}
A.eQ.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.a(s,r)
return a===s[r]},
$S:0}
A.eR.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a_()
r=!s.b.test(a)&&B.a.B(a,r)}else r=!1
return r},
$S:0}
A.eN.prototype={
$1(a){var s
A.h(a)
s=$.a_()
return!s.b.test(a)},
$S:0}
A.f4.prototype={
$2(a,b){var s,r,q
t.h.a(a)
for(s=0;s<a.length;++s){r=!1
if(s!==b){q=a[s]
if(q.length>=3){r=$.a_()
r=!r.b.test(q)}}if(r)return!0}return!1},
$S:94}
A.f0.prototype={
$1(a){var s
A.h(a)
s=$.a_()
return!s.b.test(a)},
$S:0}
A.f1.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.a(s,r)
return a===s[r]},
$S:0}
A.f3.prototype={
$1(a){var s
if(a.length>=5){s=$.a_()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.f2.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a_()
r=!s.b.test(a)&&B.a.B(a,r)}else r=!1
return r},
$S:0}
A.eO.prototype={
$1(a){var s
if(this.a)s=a==="\u0642\u0637\u0639\u0647"||a==="\u0642\u0637\u0639"
else s=a==="\u0642"
return s},
$S:0}
A.f7.prototype={
$1(a){return B.a.aa(A.h(a),"#")},
$S:0}
A.f8.prototype={
$1(a){var s
A.h(a)
if(a.length>=3){s=$.a_()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.f9.prototype={
$1(a){return a===this.a},
$S:0}
A.f_.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.Q.a(a)
s=A.H(t.N)
for(r=this.a,q=r.length,p=!this.b,o=0;o<r.length;r.length===q||(0,A.z)(r),++o){n=r[o]
m=B.a.k(n.b)
l=n.a
k=B.a.k(l)
if(k.length===0)continue
j=m.length===0
if(j&&p)continue
if(a.$1(l))s.m(0,!j?m:"name:"+k)}r=A.o(s,s.$ti.c)
B.b.ak(r)
return r},
$S:63}
A.eU.prototype={
$1(a){return A.l0(this.a,a,!1,this.b)},
$S:0}
A.eV.prototype={
$1(a){return A.l0(this.a,a,!0,this.b)},
$S:0}
A.eW.prototype={
$1(a){return A.or(this.a,a)},
$S:0}
A.eX.prototype={
$1(a){return A.oq(this.a,a)},
$S:0}
A.eY.prototype={
$1(a){return A.ox(this.a,a)},
$S:0}
A.eZ.prototype={
$1(a){return A.ov(this.a,a)},
$S:0}
A.fc.prototype={}
A.km.prototype={
$1(a){A.aj(a)
return!$.cf().h(0,a)},
$S:14}
A.kQ.prototype={
$1(a){var s=a.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString
return s},
$S:2}
A.ku.prototype={
$1(a){var s,r,q
for(s=this.a,r=s.length,q=0;q<r;++q)if(s[q]!==q<a)return!1
return!0},
$S:14}
A.kv.prototype={
$5(c7,c8,c9,d0,d1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6=this
if(!(c8>2.25)){s=c6.a.a
s=s!=null&&c8>=s}else s=!0
if(s)return
s=c6.b
r=s.length
if(c7===r){if(c9>=c6.c&&d0>=2)c6.a.a=c8
return}if(!(c7<r))return A.a(s,c7)
q=s[c7]
p=c7===r-1
o=c6.d
n=new A.kw(o,c6,c7,c8,c9,d0,d1)
m=c7===0
if(m&&r>3){l=A.na(s)
k=A.na(c6.e)
if(l!=null&&k!=null&&l.length===k.length){j=A.df(l,k,!1)
if(j<=1){r=j===0
n.$6$isOwn$lineWords$nameWords$sameButVowels(0,r?0:j+0.25,!0,3,3,r)}}}if(A.db(q)){for(s=c6.e,r=o.length,m=q+"#",i=c6.f.b,h=c7>=2,g=q.length,f=g>=2,e=c6.r>=16,++g,d=0;d<s.length;++d){if(!(d<r))return A.a(o,d)
if(o[d])continue
c=s[d]
if(c===q||c===m)n.$3$sameButVowels(d,0,!0)
else if(p&&i&&h&&f&&e&&c.length===g&&!B.a.aa(c,"#")&&B.a.B(c,q))n.$2(d,0.5)}return}if(!p){r=c7+1
if(!(r<s.length))return A.a(s,r)
r=A.db(s[r])}else r=!0
if(r)b=null
else{r=c7+1
if(!(r<s.length))return A.a(s,r)
b=s[r]}for(r=c6.e,i=b!=null,h=c7>0,g=q.length,f=g>4,e=o.length,c=c6.w,a=c6.x,a0=c9>=1,a1=d0>=2,a2=c6.r,a3=a2>=16,a4=c6.y,a5=g===3,a6=g===1,a7=c9>=2,a2=a2>=17,a8=g>=6,a9=c7+2,d=0;d<r.length;++d){if(!(d<e))return A.a(o,d)
if(o[d]||A.db(r[d]))continue
b0=!1
if(m)if(d!==0)b0=!(c&&d===1)
if(b0)continue
if(!(d<r.length))return A.a(r,d)
b1=r[d]
b0=b1.length
b2=b0>=3&&!a.h(0,b1)
b3=q===b1
if(b3)n.$4$isOwn$sameButVowels(d,0,b2,!0)
else{l=f&&B.a.B(q,"\u0627\u0644")?B.a.H(q,2):q
k=b0>4&&B.a.B(b1,"\u0627\u0644")?B.a.H(b1,2):b1
b4=A.df(l,k,!1)
b5=l.length
b6=k.length
b7=b5<b6
b8=b7?b5:b6
if(b8<=3)b8=0
else if(b8===4)b8=0.5
else if(b8<=7)b8=1
else b8=b8<=9?1.5:2
if(b4<=b8)n.$4$isOwn$sameButVowels(d,b4,b2,l===k||A.n7(l)===A.n7(k))
if(p&&a0&&a1&&a3&&b0>3&&a4.$1(d)){if(0>=g)return A.a(q,0)
b9=q.charCodeAt(0)
if(a6&&d1&&!B.aM.h(0,b1)&&B.a.B(b1,q)&&!$.cf().h(0,b9))n.$2(d,0.5)
if(a5){if(0>=b0)return A.a(b1,0)
b8=b9!==b1.charCodeAt(0)&&!$.cf().h(0,b9)&&B.a.L(b1,1,3)===B.a.H(q,1)}else b8=!1
if(b8)n.$2(d,1)}b8=!1
if(p)if(a7)b6=(b5===2||b5===3)&&a2&&b6>b5&&B.a.B(k,B.a.L(l,0,b5-1))&&!B.a.B(k,l)
else b6=b8
else b6=b8
if(b6)n.$2(d,1)
if(h&&b7)if(b5>=3){c0=A.df(l,k,!0)
if(b5>=6)b6=1
else b6=b5===5?0.5:0
if(c0<=b6){b5=b2&&b5>=4
n.$3$isOwn(d,c0+0.1,b5)}}else if(p&&b5===2&&a2&&B.a.B(k,l))n.$2(d,0.5)}b5=d+1
if(b5<r.length){if(!(b5<e))return A.a(o,b5)
b6=!o[b5]&&!A.db(r[b5])}else b6=!1
if(b6){if(!(b5<r.length))return A.a(r,b5)
c1=b1+r[b5]
if(a8){c2=A.df(q,c1,!1)
if(c2<=1)n.$4$isOwn$nameWords(d,c2+0.25,!0,2)}if(i&&c1.length>=6&&g+b.length>=6){c3=A.df(q+b,c1,!1)
if(c3>0&&c3<=1)n.$5$isOwn$lineWords$nameWords(d,c3+0.25,!0,2,2)}}if(i&&!b3&&b0>=5&&g+b.length>=5){c4=q+b
c5=A.df(c4,b1,!1)
if(c5<=(c4.length>=8?1:0.5))n.$4$isOwn$lineWords(d,c5+0.25,b2,2)
else if(a9===s.length&&B.a.B(b1,c4))n.$3$lineWords(d,0.5,2)}}},
$S:64}
A.kw.prototype={
$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,f){var s,r,q=this,p=q.a,o=a+e
B.b.ci(p,a,o,!0)
s=c?1:0
r=q.r&&f
q.b.$5(q.c+d,q.d+b,q.e+s,q.f+e,r)
B.b.ci(p,a,o,!1)},
$2(a,b){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,!1)},
$3$sameButVowels(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,c)},
$4$isOwn$sameButVowels(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,d)},
$3$isOwn(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,!1)},
$4$isOwn$nameWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,d,!1)},
$5$isOwn$lineWords$nameWords(a,b,c,d,e){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,!1)},
$4$isOwn$lineWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,1,!1)},
$3$lineWords(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,c,1,!1)},
$S:65}
A.j1.prototype={
dL(a){var s,r,q,p,o
t.cs.a(a)
s=this.b
r=A.fs(s,A.x(s).c)
s=A.f([],t.s)
for(q=a.length,p=0;p<a.length;a.length===q||(0,A.z)(a),++p){o=a[p]
if(r.h(0,o))s.push(o)}return s},
d5(a){var s,r=this.b,q=r.length
if(q===0)return'\u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629\u060c \u0648\u0642\u0645 \u0628\u062a\u0635\u0641\u064a\u062a\u0647\u0627 \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+a+'" \u0641\u0642\u0637 \u0648\u062c\u0645\u0639 \u0623\u0633\u0639\u0627\u0631\u0647\u0627.'
if(this.a.length<=120)return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0641\u064a \u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636 \u0647\u064a: ["+B.b.I(r,"\u060c ")+']. \u064a\u062c\u0628 \u0623\u0646 \u062a\u062d\u062a\u0648\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0648\u0627\u062d\u062f \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u062d\u062f\u062f\u0629\u060c \u0648\u064a\u062a\u0645 \u0627\u062d\u062a\u0633\u0627\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0623\u0633\u0639\u0627\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636.'
s=q<=300?q:40
return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 "+q+' \u0635\u0646\u0641\u0627\u064b \u0645\u0639\u062a\u0645\u062f\u0627\u064b \u0644\u0634\u0631\u0643\u0629 "'+a+'" (\u0645\u062b\u0644: '+A.lp(r,0,A.bM(s,"count",t.S),A.x(r).c).I(0,"\u060c ")+'... \u0625\u0644\u062e). \u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0644\u0634\u0631\u0643\u0629.'}}
A.j3.prototype={
$1(a){return B.a.k(A.h(a)).length===0},
$S:0}
A.j2.prototype={
$1(a){return t.eM.a(a).a.length===0},
$S:66}
A.eE.prototype={
$0(){return A.og(this.a)},
$S:23}
A.eD.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.aJ.h(0,a)},
$S:0}
A.eG.prototype={
$1(a){return t.k.a(a).b===this.a},
$S:15}
A.eH.prototype={
$1(a){return B.a.h(this.a,t.k.a(a).b)},
$S:15}
A.eI.prototype={
$2(a,b){var s=t.k
s.a(a)
return B.d.P(s.a(b).b.length,a.b.length)},
$S:68}
A.eJ.prototype={
$1(a){return t.k.a(a).b.length===this.a},
$S:15}
A.eK.prototype={
$1(a){var s
A.h(a)
s=this.a
return a.length>s.length&&A.oi(s,a)&&!B.a.h(this.b,a)},
$S:0}
A.kM.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.a7(a,b,c),m=this.a
if(m!=null&&n.a5(m)){s=A.a9(m)
if(a!==s){r=A.a7(s,b,c)
q=A.a7(A.a9(m),A.ay(m),A.ax(m))
m=this.b
p=m!=null?A.a7(A.a9(m),A.ay(m),A.ax(m)):A.a7(2100,1,1)
o=new A.ac(Date.now(),0,!1).ae(864e8)
if(!r.a5(q)&&!r.Y(p)&&!r.Y(o))return r}}return n},
$S:25}
A.kN.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.a7(a,b,c),m=this.a
if(m!=null&&n.a5(m)){s=A.a9(m)
if(a!==s){r=A.a7(s,b,c)
q=A.a7(A.a9(m),A.ay(m),A.ax(m))
m=this.b
p=m!=null?A.a7(A.a9(m),A.ay(m),A.ax(m)):A.a7(2100,1,1)
o=new A.ac(Date.now(),0,!1).ae(864e8)
if(!r.a5(q)&&!r.Y(p)&&!r.Y(o))return r}}return n},
$S:25}
A.kO.prototype={
$1(a){return B.a.b3(B.d.t(a),2,"0")},
$S:70}
A.jL.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jJ.prototype={
$1(a){var s,r=this,q=A.b_(B.a.k(a),!0).toUpperCase()
if(A.mJ(q)&&!B.b.h(r.a,q))B.b.m(r.a,q)
s=A.pW(q)
if(A.mJ(s)&&!B.b.h(r.a,s))B.b.m(r.a,s)},
$S:71}
A.jI.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:4}
A.jK.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:4}
A.S.prototype={
gcl(){var s,r=this.e
if(r==="voucher")return!0
if(r==="product")return!1
s=this.b.toLowerCase()
if(this.d>0)r=B.a.h(s,"\u0641\u0648\u0627\u062a\u0634\u0631")||B.a.h(s,"\u0641\u0648\u062a\u0634\u0631")||B.a.h(s,"\u0642\u0633\u064a\u0645\u0629")||B.a.h(s,"\u0642\u0633\u0627\u0626\u0645")||B.a.h(s,"\u0643\u0627\u0631\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a")||B.a.h(s,"\u0643\u0648\u0628\u0648\u0646")||B.a.h(s,"voucher")||B.a.h(s,"coupon")
else r=!1
return r},
aE(a){var s=this
return new A.S(s.a,s.b,a,s.d,s.e,s.f)}}
A.aW.prototype={
gbt(){var s,r=this
if(r.b==="voucher"){s=r.d
return s>0?s:r.w}return r.r==="voucher"?r.w:0}}
A.fF.prototype={}
A.fG.prototype={
$1(a){var s
t.R.a(a)
if(a==null)s=null
else{s=J.a6(a,new A.fH(),t.N)
s=s.R(0,s.$ti.i("l(w.E)").a(new A.fI()))
s=A.o(s,s.$ti.i("d.E"))}return s==null?B.f:s},
$S:72}
A.fH.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.fI.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fz.prototype={}
A.fA.prototype={
$1(a){var s=a==null?null:B.a.k(J.p(a))
return s==null?"":s},
$S:5}
A.fB.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eF.prototype={}
A.U.prototype={
gao(){var s,r=this.dy
r=r==null?null:r.c
if(r==null){r=this.Q
s=A.x(r)
s=new A.u(r,s.i("l(1)").a(new A.fY()),s.i("u<1>")).gn(0)
r=s}return r},
gb2(){var s,r=this.dy
r=r==null?null:r.d
if(r==null){r=this.as
s=A.x(r)
s=new A.u(r,s.i("l(1)").a(new A.fZ()),s.i("u<1>")).gn(0)
r=s}return r},
gah(){return this.gao()>0||this.gb2()>0},
gO(){var s=this.e,r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&this.f>0
else s=r
else s=r
return s},
gdA(){if(this.gO()){var s=this.r
s=s!=null&&s>this.f}else s=!1
return s},
gU(){return this.gO()?B.c.au(this.f-this.w,0,1/0):0},
ga6(){if(this.e!=="combo_spend")var s=this.x==="AND"&&this.y.length>1
else s=!0
return s},
gW(){var s,r=this.cy
if(r.length!==0){s=A.x(r)
return new A.u(r,s.i("l(1)").a(new A.h_()),s.i("u<1>")).V(0,0,new A.h0(),t.i)}return this.ay}}
A.fY.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.fZ.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.h_.prototype={
$1(a){return t.G.a(a).gcl()},
$S:26}
A.h0.prototype={
$2(a,b){A.aJ(a)
t.G.a(b)
return a+(b.gcl()?b.d*b.c:0)},
$S:24}
A.fM.prototype={
$1(a){var s,r,q,p,o,n=null,m="imageUrl",l=A.ag(t.f.a(a),t.N,t.z),k=l.j(0,"giftId")
k=k==null?n:J.p(k)
if(k==null)k=""
s=l.j(0,"giftName")
s=s==null?n:J.p(s)
if(s==null)s=""
r=A.J(l.j(0,"quantity"))
r=r==null?n:B.c.D(r)
if(r==null)r=1
q=A.J(l.j(0,"unitValue"))
if(q==null)q=n
if(q==null)q=0
p=l.j(0,"giftType")
p=p==null?n:J.p(p)
if(p==null)p="product"
o=A.lx(l.j(0,m))
return new A.S(k,s,r,q,p,(o==null?n:o.length!==0)===!0?A.h(l.j(0,m)):n)},
$S:74}
A.fN.prototype={
$1(a){return t.G.a(a).a.length!==0},
$S:26}
A.fO.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.fQ.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fR.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.fS.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fT.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.fU.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fV.prototype={
$1(a){return B.a.k(J.p(a))},
$S:5}
A.fW.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fX.prototype={
$1(a){var s,r,q,p,o,n,m=null,l=A.ag(t.f.a(a),t.N,t.z),k=l.j(0,"kind"),j=(k==null?m:J.p(k))==="gift"?"gift":"voucher"
k=l.j(0,"imageUrl")
if(k!=null)J.p(k)
k=l.j(0,"id")
k=k==null?m:J.p(k)
if(k==null)k=""
s=l.j(0,"label")
s=s==null?m:J.p(s)
if(s==null)s=""
r=A.J(l.j(0,"voucherAmount"))
if(r==null)r=m
if(r==null)r=0
q=l.j(0,"giftId")
q=q==null?m:J.p(q)
if(q==null)q=""
p=l.j(0,"giftName")
p=p==null?m:J.p(p)
if(p==null)p=""
o=l.j(0,"giftType")
o=o==null?m:J.p(o)
if(o==null)o=j==="voucher"?"voucher":"product"
n=A.J(l.j(0,"unitValue"))
if(n==null)n=m
if(n==null)n=0
l=A.J(l.j(0,"quantity"))
if(l!=null)B.c.D(l)
return new A.aW(k,j,s,r,q,p,o,n)},
$S:75}
A.fP.prototype={
$1(a){var s
t.J.a(a)
if(a.b==="gift")s=a.e.length!==0||a.f.length!==0
else s=a.gbt()>0||a.c.length!==0
return s},
$S:76}
A.kI.prototype={
$1(a){var s=t.N
return A.mi(A.kE(A.h(a)).cp(new A.kH(),s),s)},
$S:27}
A.kH.prototype={
$1(a){return A.h(a)},
$S:4}
A.kJ.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=t.f,d=t.N,c=t.z,b=A.ag(e.a(B.h.aG(A.h(a),null)),d,c)
c=A.ag(e.a(b.j(0,"campaign")),d,c)
s=new A.ea(c)
d=A.J(b.j(0,"imageCount"))
e=d==null?null:B.c.D(d)
if(e==null)e=1
d=s.aK("targetCompany")
r=s.gcm()
q=A.bo(c.j(0,"requiredProducts"))
p=A.bo(c.j(0,"registeredBarcodes"))
o=s.bA("registeredProductCount")
n=s.aK("retailChainName")
m=A.bo(c.j(0,"allowedBranches"))
l=J.M(c.j(0,"isAllBranches"),!1)
k=s.gca()
j=s.aK("customPrompt")
i=J.M(c.j(0,"allowMultipleChances"),!0)
h=s.b6("multiplierBasis","both")
g=s.bA("maxChancesPerReceipt")
f=s.gby()
return A.pH(J.M(c.j(0,"allowComplementaryReceipts"),!0),i,m,j,e,!l,g,r,h,f,p,k,o,q,n,d)},
$S:4}
A.kK.prototype={
$1(a){var s=t.N
return A.mi(A.kC(A.h(a)).cp(new A.kG(),s),s)},
$S:27}
A.kG.prototype={
$1(a){return A.h(a)},
$S:4}
A.bH.prototype={
F(a){var s=this.a.j(0,a)
return B.a.k(A.j(s==null?"":s))},
gbv(){var s="receiptSignature",r=this.a
return r.j(0,s)==null?null:new A.bH(A.ag(t.f.a(r.j(0,s)),t.N,t.z))},
$idY:1}
A.ea.prototype={
b6(a,b){var s=this.a.j(0,a)
return A.j(s==null?b:s)},
aK(a){return this.b6(a,"")},
bA(a){var s=A.J(this.a.j(0,a))
s=s==null?null:B.c.D(s)
return s==null?0:s},
gcm(){var s=A.J(this.a.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gby(){var s,r,q,p,o,n=this,m=n.b
if(m===$){s=A.f([],t.n)
for(r=J.E(A.c9(n.a.j(0,"promotionalRules"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(A.mv(A.ag(q.a(r.gp()),p,o)))
n.b!==$&&A.nz()
n.b=s
m=s}return m},
gca(){var s,r,q,p,o,n=this,m=n.c
if(m===$){s=A.f([],t.ft)
for(r=J.E(A.c9(n.a.j(0,"registeredBranches"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(new A.bH(A.ag(q.a(r.gp()),p,o)))
n.c!==$&&A.nz()
n.c=s
m=s}return m}}
A.kD.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this.a,a4=A.j(a3.j(0,"reading"))
a3=A.J(a3.j(0,"imageCount"))
a3=a3==null?null:B.c.D(a3)
if(a3==null)a3=1
s=new A.e1()
$.kS()
s.bB()
r=this.b
q=r.aK("targetCompany")
p=r.gcm()
o=r.a
n=A.bo(o.j(0,"requiredProducts"))
m=this.c
l=t.N
l=A.Y(l,l)
for(k=m.length,j=0;j<m.length;m.length===k||(0,A.z)(m),++j){i=m[j]
l.q(0,i.a,i.b)}k=r.aK("retailChainName")
h=A.bo(o.j(0,"allowedBranches"))
g=J.M(o.j(0,"isAllBranches"),!1)
f=r.gca()
e=A.bo(o.j(0,"campaignBranchIds"))
d=A.bo(o.j(0,"campaignBranchNames"))
c=o.j(0,"startMs")
c=c==null?null:A.me(B.c.D(A.d7(c)))
b=o.j(0,"endMs")
b=b==null?null:A.me(B.c.D(A.d7(b)))
a=J.M(o.j(0,"allowMultipleChances"),!0)
a0=r.b6("multiplierBasis","both")
a1=r.bA("maxChancesPerReceipt")
a2=r.gby()
r=r.b6("spendLadderMode","exclusive")
return A.cG(a4,0,J.M(o.j(0,"allowComplementaryReceipts"),!0),a,h,e,d,l,m,b,a3,!g,a1,p,a0,"server",a2,f,n,k,r,c,s,q)},
$S:78}
A.kF.prototype={
$2(a,b){return A.aj(a)+t.E.a(b).b},
$S:9};(function aliases(){var s=J.bh.prototype
s.cA=s.t
s=A.d.prototype
s.R=s.X})();(function installTearOffs(){var s=hunkHelpers._static_2,r=hunkHelpers.installInstanceTearOff,q=hunkHelpers._static_0,p=hunkHelpers._static_1,o=hunkHelpers.installStaticTearOff,n=hunkHelpers._instance_0u
s(J,"qI","oT",79)
r(J.b3.prototype,"gd6",1,1,null,["$2","$1"],["cb","h"],32,0,0)
q(A,"qV","oX",16)
p(A,"re","q3",11)
p(A,"rf","q4",11)
p(A,"rg","q5",11)
q(A,"np","r9",3)
o(A,"rl",5,null,["$5"],["r3"],81,0)
o(A,"rq",4,null,["$1$4","$4"],["ks",function(a,b,c,d){return A.ks(a,b,c,d,t.z)}],82,0)
o(A,"rs",5,null,["$2$5","$5"],["lB",function(a,b,c,d,e){var m=t.z
return A.lB(a,b,c,d,e,m,m)}],83,0)
o(A,"rr",6,null,["$3$6"],["nj"],84,0)
o(A,"ro",4,null,["$1$4","$4"],["nh",function(a,b,c,d){return A.nh(a,b,c,d,t.z)}],85,0)
o(A,"rp",4,null,["$2$4","$4"],["ni",function(a,b,c,d){var m=t.z
return A.ni(a,b,c,d,m,m)}],86,0)
o(A,"rn",4,null,["$3$4","$4"],["ng",function(a,b,c,d){var m=t.z
return A.ng(a,b,c,d,m,m,m)}],87,0)
o(A,"rj",5,null,["$5"],["r2"],88,0)
o(A,"rt",4,null,["$4"],["nk"],89,0)
o(A,"ri",5,null,["$5"],["r1"],90,0)
o(A,"rh",5,null,["$5"],["r0"],91,0)
o(A,"rm",4,null,["$4"],["r4"],92,0)
o(A,"rk",5,null,["$5"],["nf"],93,0)
p(A,"rB","qz",17)
p(A,"rZ","pg",1)
p(A,"t0","mC",1)
p(A,"nw","pw",1)
p(A,"lK","cD",4)
s(A,"t_","mz",6)
n(A.cB.prototype,"gcI","cJ",3)
p(A,"ny","qW",62)})();(function inheritance(){var s=hunkHelpers.mixin,r=hunkHelpers.inherit,q=hunkHelpers.inheritMany
r(A.k,null)
q(A.k,[A.l5,J.dC,A.cH,J.bs,A.Q,A.A,A.jG,A.d,A.am,A.cs,A.bF,A.cK,A.cI,A.cN,A.W,A.bl,A.I,A.aB,A.ch,A.bI,A.aX,A.bg,A.jN,A.fv,A.cj,A.cZ,A.fq,A.b5,A.as,A.b4,A.bw,A.cR,A.c3,A.e2,A.el,A.k6,A.aO,A.ed,A.en,A.d_,A.e8,A.aC,A.aq,A.b9,A.aa,A.e9,A.ej,A.O,A.c6,A.c7,A.ep,A.cQ,A.eg,A.aA,A.d5,A.eo,A.dv,A.dx,A.k9,A.ac,A.ar,A.dS,A.cJ,A.jW,A.fe,A.T,A.ad,A.em,A.e1,A.dZ,A.bC,A.fJ,A.F,A.cB,A.bK,A.N,A.bS,A.b0,A.bV,A.fc,A.j1,A.S,A.aW,A.fF,A.fz,A.eF,A.U,A.bH,A.ea])
q(J.dC,[J.dF,J.cl,J.Z,J.cm,J.cn,J.bX,J.b3])
q(J.Z,[J.bh,J.D,A.bY,A.cv])
q(J.bh,[J.dT,J.bE,J.aG])
r(J.dE,A.cH)
r(J.fl,J.D)
q(J.bX,[J.ck,J.dG])
q(A.Q,[A.cq,A.b7,A.dH,A.e5,A.e_,A.ec,A.cp,A.dp,A.aU,A.cM,A.e4,A.c0,A.dw])
r(A.c1,A.A)
r(A.bu,A.c1)
q(A.d,[A.v,A.b6,A.u,A.jM,A.jH,A.bG,A.e7,A.ek,A.bm])
q(A.v,[A.w,A.aN,A.al,A.a8,A.cP])
q(A.w,[A.bD,A.C,A.eh,A.ef])
r(A.b1,A.b6)
q(A.I,[A.c2,A.aM,A.cO,A.ee])
r(A.cr,A.c2)
r(A.aQ,A.aB)
q(A.aQ,[A.aR,A.cW,A.ai,A.c5,A.cX,A.bc])
r(A.ci,A.ch)
q(A.aX,[A.bW,A.cY,A.d6])
q(A.bW,[A.ak,A.b2])
q(A.bg,[A.dt,A.du,A.e3,A.ky,A.kA,A.jQ,A.jP,A.kk,A.k4,A.jV,A.kf,A.ft,A.fg,A.kP,A.fE,A.fD,A.iE,A.iF,A.iG,A.iH,A.iJ,A.iD,A.hn,A.hp,A.hr,A.iC,A.iy,A.iB,A.iz,A.iA,A.iY,A.iW,A.iX,A.iV,A.iu,A.iQ,A.ip,A.iq,A.ir,A.j_,A.ia,A.ib,A.i9,A.hf,A.hh,A.hj,A.hk,A.hm,A.ha,A.hb,A.hc,A.h7,A.h8,A.h9,A.is,A.it,A.h1,A.h2,A.h3,A.iv,A.iw,A.ix,A.ic,A.ie,A.ig,A.ij,A.ik,A.ih,A.iS,A.iT,A.iR,A.i5,A.i6,A.iM,A.iO,A.iP,A.iN,A.hZ,A.ht,A.hu,A.hv,A.hC,A.hD,A.hE,A.hF,A.hG,A.hH,A.hI,A.hJ,A.hw,A.hx,A.hy,A.hz,A.hA,A.hB,A.hs,A.i0,A.i1,A.hL,A.hM,A.hN,A.hR,A.hS,A.hT,A.hU,A.hV,A.hW,A.hX,A.hY,A.hO,A.hP,A.hQ,A.h5,A.im,A.i3,A.i4,A.j4,A.j5,A.j6,A.j7,A.j8,A.fd,A.eu,A.ev,A.ew,A.ex,A.ey,A.ez,A.eA,A.eB,A.eC,A.jd,A.je,A.jf,A.jq,A.jb,A.jx,A.jy,A.jz,A.jB,A.jg,A.ji,A.jj,A.jl,A.jm,A.jn,A.jo,A.jp,A.jr,A.js,A.jt,A.jv,A.jF,A.jE,A.ja,A.eS,A.f5,A.eM,A.eP,A.eQ,A.eR,A.eN,A.f0,A.f1,A.f3,A.f2,A.eO,A.f7,A.f8,A.f9,A.f_,A.eU,A.eV,A.eW,A.eX,A.eY,A.eZ,A.km,A.kQ,A.ku,A.kv,A.kw,A.j3,A.j2,A.eD,A.eG,A.eH,A.eJ,A.eK,A.kM,A.kN,A.kO,A.jL,A.jJ,A.jI,A.jK,A.fG,A.fH,A.fI,A.fA,A.fB,A.fY,A.fZ,A.h_,A.fM,A.fN,A.fO,A.fQ,A.fR,A.fS,A.fT,A.fU,A.fV,A.fW,A.fX,A.fP,A.kI,A.kH,A.kJ,A.kK,A.kG])
q(A.dt,[A.fw,A.jR,A.jS,A.kh,A.kg,A.jX,A.k0,A.k_,A.jZ,A.jY,A.k3,A.k2,A.k1,A.jU,A.jT,A.ke,A.kd,A.kr,A.dy,A.hd,A.he,A.id,A.il,A.fL,A.fK,A.jA,A.jc,A.eE,A.kD])
r(A.cx,A.b7)
q(A.e3,[A.e0,A.bU])
q(A.du,[A.fm,A.kz,A.kl,A.kt,A.k5,A.fj,A.fr,A.fu,A.ka,A.fi,A.fh,A.iI,A.iK,A.ho,A.hq,A.iL,A.iZ,A.i7,A.i8,A.hg,A.hi,A.hl,A.ii,A.iU,A.jC,A.jD,A.jh,A.jk,A.ju,A.jw,A.j9,A.f4,A.eI,A.h0,A.kF])
r(A.co,A.aM)
q(A.cv,[A.dJ,A.bZ])
q(A.bZ,[A.cS,A.cU])
r(A.cT,A.cS)
r(A.ct,A.cT)
r(A.cV,A.cU)
r(A.cu,A.cV)
q(A.ct,[A.dK,A.dL])
q(A.cu,[A.dM,A.dN,A.dO,A.dP,A.dQ,A.cw,A.dR])
r(A.d0,A.ec)
q(A.c6,[A.eb,A.ei])
r(A.ba,A.cY)
r(A.cL,A.d6)
r(A.dI,A.cp)
r(A.fn,A.dv)
q(A.dx,[A.fp,A.fo])
r(A.k8,A.k9)
q(A.aU,[A.cE,A.dB])
s(A.c1,A.bl)
s(A.cS,A.A)
s(A.cT,A.W)
s(A.cU,A.A)
s(A.cV,A.W)
s(A.c2,A.d5)
s(A.d6,A.eo)})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{b:"int",t:"double",at:"num",c:"String",l:"bool",ad:"Null",q:"List",k:"Object",K:"Map",X:"JSObject"},mangledNames:{},types:["l(c)","l(U)","c(aV)","~()","c(c)","c(@)","b(U,U)","l(N)","S(S)","b(b,F)","N(N)","~(~())","ad()","t(t,N)","l(b)","l(T<b,c>)","b()","@(@)","ad(@)","~(@,@)","~(k?,k?)","t(t,t)","t(t,F)","c()","t(t,S)","ac(b,b,b)","l(S)","X(c)","0&()","@(c)","@(@,c)","ad(aG,aG)","l(c_[b])","b(F,F)","q<F>()","q<U>()","k?(k?)","X(k,ae)","l(b0)","N(c)","ao<c>(c)","ao<c>()","l(N,N)","~(@)","ad(@,ae)","c(K<c,c>)","q<bK>()","c(T<b,U>)","c(dY)","l(+(c,c))","N(@)","b(T<U,b>,T<U,b>)","K<c,@>(N)","~(b,@)","bV()","l(F)","b(b,N)","c?()","t(U)","c(F)","c(t)","l(bB)","K<c,@>(k?)","q<c>(l(c))","~(b,t,b,b,l)","~(b,t{isOwn:l,lineWords:b,nameWords:b,sameButVowels:l})","l(+barcode,name(c,c))","ad(k,ae)","b(T<b,c>,T<b,c>)","ad(~())","c(b)","~(c)","q<c>(k?)","q<F>(q<U>{generalAcceptedLines:ao<c>?})","S(@)","aW(K<@,@>)","l(aW)","q<F>(q<F>)","aL<bS>()","b(@,@)","~(q<F>)","~(m?,B?,m,k,ae)","0^(m?,B?,m,0^())<k?>","0^(m?,B?,m,0^(1^),1^)<k?,k?>","0^(m?,B?,m,0^(1^,2^),1^,2^)<k?,k?,k?>","0^()(m,B,m,0^())<k?>","0^(1^)(m,B,m,0^(1^))<k?,k?>","0^(1^,2^)(m,B,m,0^(1^,2^))<k?,k?,k?>","aq?(m,B,m,k,ae?)","~(m?,B?,m,~())","aP(m,B,m,ar,~())","aP(m,B,m,ar,~(aP))","~(m,B,m,c)","m(m?,B?,m,e6?,K<k?,k?>?)","l(q<c>,b)"],interceptorsByTag:null,leafTags:null,arrayRti:Symbol("$ti"),rttc:{"2;":(a,b)=>c=>c instanceof A.aR&&a.b(c.a)&&b.b(c.b),"2;barcode,name":(a,b)=>c=>c instanceof A.cW&&a.b(c.a)&&b.b(c.b),"2;brands,company":(a,b)=>c=>c instanceof A.ai&&a.b(c.a)&&b.b(c.b),"2;eligibleNet,invoiceNet":(a,b)=>c=>c instanceof A.c5&&a.b(c.a)&&b.b(c.b),"2;indices,results":(a,b)=>c=>c instanceof A.cX&&a.b(c.a)&&b.b(c.b),"2;name,size":(a,b)=>c=>c instanceof A.bc&&a.b(c.a)&&b.b(c.b)}}
A.qn(v.typeUniverse,JSON.parse('{"aG":"bh","dT":"bh","bE":"bh","tn":"bY","dF":{"l":[],"L":[]},"cl":{"L":[]},"Z":{"X":[]},"bh":{"Z":[],"X":[]},"D":{"q":["1"],"Z":[],"v":["1"],"X":[],"d":["1"]},"dE":{"cH":[]},"fl":{"D":["1"],"q":["1"],"Z":[],"v":["1"],"X":[],"d":["1"]},"bs":{"G":["1"]},"bX":{"t":[],"at":[],"au":["at"]},"ck":{"t":[],"b":[],"at":[],"au":["at"],"L":[]},"dG":{"t":[],"at":[],"au":["at"],"L":[]},"b3":{"c":[],"au":["c"],"c_":[],"L":[]},"cq":{"Q":[]},"bu":{"A":["b"],"bl":["b"],"q":["b"],"v":["b"],"d":["b"],"A.E":"b","bl.E":"b"},"v":{"d":["1"]},"w":{"v":["1"],"d":["1"]},"bD":{"w":["1"],"v":["1"],"d":["1"],"w.E":"1","d.E":"1"},"am":{"G":["1"]},"b6":{"d":["2"],"d.E":"2"},"b1":{"b6":["1","2"],"v":["2"],"d":["2"],"d.E":"2"},"cs":{"G":["2"]},"C":{"w":["2"],"v":["2"],"d":["2"],"w.E":"2","d.E":"2"},"u":{"d":["1"],"d.E":"1"},"bF":{"G":["1"]},"jM":{"d":["1"],"d.E":"1"},"cK":{"G":["1"]},"jH":{"d":["1"],"d.E":"1"},"cI":{"G":["1"]},"bG":{"d":["1"],"d.E":"1"},"cN":{"G":["1"]},"c1":{"A":["1"],"bl":["1"],"q":["1"],"v":["1"],"d":["1"]},"eh":{"w":["b"],"v":["b"],"d":["b"],"w.E":"b","d.E":"b"},"cr":{"I":["b","1"],"d5":["b","1"],"K":["b","1"],"I.K":"b","I.V":"1"},"aR":{"aQ":[],"aB":[]},"cW":{"aQ":[],"aB":[]},"ai":{"aQ":[],"aB":[]},"c5":{"aQ":[],"aB":[]},"cX":{"aQ":[],"aB":[]},"bc":{"aQ":[],"aB":[]},"ch":{"K":["1","2"]},"ci":{"ch":["1","2"],"K":["1","2"]},"bI":{"G":["1"]},"bW":{"aX":["1"],"ao":["1"],"v":["1"],"d":["1"]},"ak":{"bW":["1"],"aX":["1"],"ao":["1"],"v":["1"],"d":["1"]},"b2":{"bW":["1"],"aX":["1"],"ao":["1"],"v":["1"],"d":["1"]},"cx":{"b7":[],"Q":[]},"dH":{"Q":[]},"e5":{"Q":[]},"cZ":{"ae":[]},"bg":{"bv":[]},"dt":{"bv":[]},"du":{"bv":[]},"e3":{"bv":[]},"e0":{"bv":[]},"bU":{"bv":[]},"e_":{"Q":[]},"aM":{"I":["1","2"],"l7":["1","2"],"K":["1","2"],"I.K":"1","I.V":"2"},"aN":{"v":["1"],"d":["1"],"d.E":"1"},"b5":{"G":["1"]},"al":{"v":["1"],"d":["1"],"d.E":"1"},"as":{"G":["1"]},"a8":{"v":["T<1,2>"],"d":["T<1,2>"],"d.E":"T<1,2>"},"b4":{"G":["T<1,2>"]},"co":{"aM":["1","2"],"I":["1","2"],"l7":["1","2"],"K":["1","2"],"I.K":"1","I.V":"2"},"aQ":{"aB":[]},"bw":{"pQ":[],"c_":[]},"cR":{"bB":[],"aV":[]},"e7":{"d":["bB"],"d.E":"bB"},"c3":{"G":["bB"]},"e2":{"aV":[]},"ek":{"d":["aV"],"d.E":"aV"},"el":{"G":["aV"]},"bY":{"Z":[],"X":[],"L":[]},"cv":{"Z":[],"X":[]},"dJ":{"Z":[],"X":[],"L":[]},"bZ":{"av":["1"],"Z":[],"X":[]},"ct":{"A":["t"],"q":["t"],"av":["t"],"Z":[],"v":["t"],"X":[],"d":["t"],"W":["t"]},"cu":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"]},"dK":{"A":["t"],"q":["t"],"av":["t"],"Z":[],"v":["t"],"X":[],"d":["t"],"W":["t"],"L":[],"A.E":"t","W.E":"t"},"dL":{"A":["t"],"q":["t"],"av":["t"],"Z":[],"v":["t"],"X":[],"d":["t"],"W":["t"],"L":[],"A.E":"t","W.E":"t"},"dM":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"dN":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"dO":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"dP":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"dQ":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"cw":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"dR":{"A":["b"],"q":["b"],"av":["b"],"Z":[],"v":["b"],"X":[],"d":["b"],"W":["b"],"L":[],"A.E":"b","W.E":"b"},"ec":{"Q":[]},"d0":{"b7":[],"Q":[]},"aq":{"Q":[]},"d_":{"aP":[]},"aC":{"G":["1"]},"bm":{"d":["1"],"d.E":"1"},"aa":{"aL":["1"]},"c6":{"m":[]},"eb":{"c6":[],"m":[]},"ei":{"c6":[],"m":[]},"c7":{"B":[]},"ep":{"e6":[]},"cO":{"I":["1","2"],"K":["1","2"],"I.K":"1","I.V":"2"},"cP":{"v":["1"],"d":["1"],"d.E":"1"},"cQ":{"G":["1"]},"ba":{"aX":["1"],"mo":["1"],"ao":["1"],"v":["1"],"d":["1"]},"aA":{"G":["1"]},"A":{"q":["1"],"v":["1"],"d":["1"]},"I":{"K":["1","2"]},"c2":{"I":["1","2"],"d5":["1","2"],"K":["1","2"]},"aX":{"ao":["1"],"v":["1"],"d":["1"]},"cY":{"aX":["1"],"ao":["1"],"v":["1"],"d":["1"]},"cL":{"aX":["1"],"eo":["1"],"ao":["1"],"v":["1"],"d":["1"]},"ee":{"I":["c","@"],"K":["c","@"],"I.K":"c","I.V":"@"},"ef":{"w":["c"],"v":["c"],"d":["c"],"w.E":"c","d.E":"c"},"cp":{"Q":[]},"dI":{"Q":[]},"ac":{"au":["ac"]},"t":{"at":[],"au":["at"]},"ar":{"au":["ar"]},"b":{"at":[],"au":["at"]},"q":{"v":["1"],"d":["1"]},"at":{"au":["at"]},"bB":{"aV":[]},"ao":{"v":["1"],"d":["1"]},"c":{"au":["c"],"c_":[]},"dp":{"Q":[]},"b7":{"Q":[]},"aU":{"Q":[]},"cE":{"Q":[]},"dB":{"Q":[]},"cM":{"Q":[]},"e4":{"Q":[]},"c0":{"Q":[]},"dw":{"Q":[]},"dS":{"Q":[]},"cJ":{"Q":[]},"em":{"ae":[]},"dZ":{"G":["b"]},"bC":{"pX":[]},"bH":{"dY":[]},"oO":{"q":["b"],"v":["b"],"d":["b"]},"q1":{"q":["b"],"v":["b"],"d":["b"]},"q0":{"q":["b"],"v":["b"],"d":["b"]},"oM":{"q":["b"],"v":["b"],"d":["b"]},"pZ":{"q":["b"],"v":["b"],"d":["b"]},"oN":{"q":["b"],"v":["b"],"d":["b"]},"q_":{"q":["b"],"v":["b"],"d":["b"]},"oI":{"q":["t"],"v":["t"],"d":["t"]},"oJ":{"q":["t"],"v":["t"],"d":["t"]}}'))
A.qm(v.typeUniverse,JSON.parse('{"v":1,"c1":1,"bZ":1,"c2":2,"cY":1,"d6":1,"dv":2,"dx":2}'))
var u={i:"(^|\\s)(\u0627\u0644\u062f\u0631\u0629|\u0627\u0644\u062f\u0631\u0647|\u062f\u0631\u0629|\u062f\u0631\u0647|\u062f\\s*\u0631\\s*[\u0647\u0629]|dorra|durra)(\\s|$)",c:"Error handler must accept one Object or one Object and a StackTrace as arguments, and return a value of the returned future's type",b:"\u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0639\u062a\u0645\u062f",l:"\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b \u0648\u063a\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631",d:"\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."}
var t=(function rtii(){var s=A.a3
return{A:s("bS"),t:s("aq"),b_:s("b0"),I:s("bu"),e8:s("au<@>"),P:s("ak<c>"),dy:s("ac"),w:s("ar"),gw:s("v<@>"),B:s("Q"),O:s("N"),Z:s("bv"),r:s("b2<c>"),cs:s("d<c>"),hf:s("d<@>"),d:s("D<b0>"),c:s("D<N>"),ce:s("D<S>"),ez:s("D<K<c,k>>"),gE:s("D<K<c,c>>"),c7:s("D<K<c,@>>"),q:s("D<F>"),n:s("D<U>"),cg:s("D<+barcode,name(c,c)>"),dM:s("D<aW>"),s:s("D<c>"),ft:s("D<bH>"),fs:s("D<bK>"),gn:s("D<@>"),Y:s("D<b>"),T:s("cl"),m:s("X"),g:s("aG"),aU:s("av<@>"),aX:s("Z"),G:s("S"),dl:s("q<N>"),dW:s("q<K<c,c>>"),bz:s("q<F>"),gP:s("q<F>()"),L:s("q<U>"),h:s("q<c>"),cl:s("q<bK>"),j:s("q<@>"),bW:s("q<b>"),bg:s("T<U,b>"),fn:s("T<b,U>"),k:s("T<b,c>"),ax:s("K<c,p7>"),ck:s("K<c,c>"),b:s("K<c,@>"),f:s("K<@,@>"),E:s("F"),a:s("ad"),K:s("k"),eh:s("c_"),gI:s("p7"),p:s("U"),dj:s("dY"),gT:s("ts"),bQ:s("+()"),fz:s("+(c,c)"),eM:s("+barcode,name(c,c)"),e:s("bB"),J:s("aW"),C:s("ao<c>"),l:s("ae"),N:s("c"),gQ:s("c(aV)"),aF:s("aP"),dm:s("L"),eK:s("b7"),ak:s("bE"),am:s("cL<c>"),U:s("u<c>"),x:s("m"),_:s("aa<@>"),el:s("bm<+(c,c)>"),c3:s("bm<c>"),ek:s("O<~(m,B,m,k,ae)>"),y:s("l"),al:s("l(k)"),Q:s("l(c)"),i:s("t"),z:s("@"),fO:s("@()"),v:s("@(k)"),W:s("@(k,ae)"),S:s("b"),eH:s("aL<ad>?"),an:s("X?"),d7:s("q<N>?"),bk:s("q<c>?"),R:s("q<@>?"),aK:s("K<k?,k?>?"),X:s("k?"),g5:s("ao<c>?"),gO:s("ae?"),dk:s("c?"),ey:s("c(aV)?"),D:s("m?"),u:s("B?"),fr:s("e6?"),F:s("b9<@,@>?"),V:s("eg?"),fQ:s("l?"),cD:s("t?"),h6:s("b?"),e6:s("at?"),o:s("at"),H:s("~"),M:s("~()"),cA:s("~(c,@)"),cB:s("~(aP)")}})();(function constants(){var s=hunkHelpers.makeConstList
B.M=J.dC.prototype
B.b=J.D.prototype
B.d=J.ck.prototype
B.c=J.bX.prototype
B.a=J.b3.prototype
B.N=J.aG.prototype
B.O=J.Z.prototype
B.v=J.dT.prototype
B.p=J.bE.prototype
B.r=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.C=function() {
  var toStringFunction = Object.prototype.toString;
  function getTag(o) {
    var s = toStringFunction.call(o);
    return s.substring(8, s.length - 1);
  }
  function getUnknownTag(object, tag) {
    if (/^HTML[A-Z].*Element$/.test(tag)) {
      var name = toStringFunction.call(object);
      if (name == "[object Object]") return null;
      return "HTMLElement";
    }
  }
  function getUnknownTagGenericBrowser(object, tag) {
    if (object instanceof HTMLElement) return "HTMLElement";
    return getUnknownTag(object, tag);
  }
  function prototypeForTag(tag) {
    if (typeof window == "undefined") return null;
    if (typeof window[tag] == "undefined") return null;
    var constructor = window[tag];
    if (typeof constructor != "function") return null;
    return constructor.prototype;
  }
  function discriminator(tag) { return null; }
  var isBrowser = typeof HTMLElement == "function";
  return {
    getTag: getTag,
    getUnknownTag: isBrowser ? getUnknownTagGenericBrowser : getUnknownTag,
    prototypeForTag: prototypeForTag,
    discriminator: discriminator };
}
B.H=function(getTagFallback) {
  return function(hooks) {
    if (typeof navigator != "object") return hooks;
    var userAgent = navigator.userAgent;
    if (typeof userAgent != "string") return hooks;
    if (userAgent.indexOf("DumpRenderTree") >= 0) return hooks;
    if (userAgent.indexOf("Chrome") >= 0) {
      function confirm(p) {
        return typeof window == "object" && window[p] && window[p].name == p;
      }
      if (confirm("Window") && confirm("HTMLElement")) return hooks;
    }
    hooks.getTag = getTagFallback;
  };
}
B.D=function(hooks) {
  if (typeof dartExperimentalFixupGetTag != "function") return hooks;
  hooks.getTag = dartExperimentalFixupGetTag(hooks.getTag);
}
B.G=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Firefox") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "GeoGeolocation": "Geolocation",
    "Location": "!Location",
    "WorkerMessageEvent": "MessageEvent",
    "XMLDocument": "!Document"};
  function getTagFirefox(o) {
    var tag = getTag(o);
    return quickMap[tag] || tag;
  }
  hooks.getTag = getTagFirefox;
}
B.F=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Trident/") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "HTMLDDElement": "HTMLElement",
    "HTMLDTElement": "HTMLElement",
    "HTMLPhraseElement": "HTMLElement",
    "Position": "Geoposition"
  };
  function getTagIE(o) {
    var tag = getTag(o);
    var newTag = quickMap[tag];
    if (newTag) return newTag;
    if (tag == "Object") {
      if (window.DataView && (o instanceof window.DataView)) return "DataView";
    }
    return tag;
  }
  function prototypeForTagIE(tag) {
    var constructor = window[tag];
    if (constructor == null) return null;
    return constructor.prototype;
  }
  hooks.getTag = getTagIE;
  hooks.prototypeForTag = prototypeForTagIE;
}
B.E=function(hooks) {
  var getTag = hooks.getTag;
  var prototypeForTag = hooks.prototypeForTag;
  function getTagFixed(o) {
    var tag = getTag(o);
    if (tag == "Document") {
      if (!!o.xmlVersion) return "!Document";
      return "!HTMLDocument";
    }
    return tag;
  }
  function prototypeForTagFixed(tag) {
    if (tag == "Document") return null;
    return prototypeForTag(tag);
  }
  hooks.getTag = getTagFixed;
  hooks.prototypeForTag = prototypeForTagFixed;
}
B.q=function(hooks) { return hooks; }

B.h=new A.fn()
B.I=new A.dS()
B.n=new A.fJ()
B.i=new A.jG()
B.e=new A.ei()
B.J=new A.em()
B.u={}
B.k=new A.ak(B.u,0,t.P)
B.K=new A.bV(B.k,B.k)
B.L=new A.ar(0)
B.P=new A.fo(null)
B.Q=new A.fp(null)
B.R=s(["\u06f0","\u06f1","\u06f2","\u06f3","\u06f4","\u06f5","\u06f6","\u06f7","\u06f8","\u06f9"],t.s)
B.t=s(["0","1","2","3","4","5","6","7","8","9"],t.s)
B.Z=s(["\u0643\u0627\u062f\u0628\u0648\u0631\u064a","\u0643\u062f\u0628\u0648\u0631\u064a","cadbury","\u062f\u064a\u0631\u064a \u0645\u064a\u0644\u0643","\u062f\u064a\u0631\u0649 \u0645\u064a\u0644\u0643","dairy milk","\u0645\u0648\u0631\u0648","moro","\u0628\u0627\u0628\u0644\u064a","\u0628\u0627\u0628\u0644\u0649","bubbly","\u0627\u0648\u0631\u064a\u0648","\u0623\u0648\u0631\u064a\u0648","oreo","\u0628\u0648\u0631\u064a\u0648","\u0645\u0627\u0646\u062f\u0648\u0644\u064a\u0646","\u0645\u0646\u062f\u0648\u0644\u064a\u0646","mandolin","\u0641\u0644\u064a\u0643","flake","\u0633\u064a \u062f\u064a \u0627\u0645","\u0633\u0649 \u062f\u0649 \u0627\u0645","cdm","\u062a\u0648\u0643","tuc","\u062a\u0631\u0627\u064a\u062f\u0646\u062a","trident","\u0643\u0644\u0648\u0631\u062a\u0633","clorets","\u0647\u0648\u0644\u0632","halls","\u062a\u0627\u0646\u062c","tang"],t.s)
B.a0=s(["\u0634\u0631\u0643\u0647","\u0634\u0631\u0643\u0629","company","\u0643\u0644 \u0645\u0646\u062a\u062c\u0627\u062a","\u062c\u0645\u064a\u0639 \u0645\u0646\u062a\u062c\u0627\u062a","all products"],t.s)
B.a4=s(["\u0660","\u0661","\u0662","\u0663","\u0664","\u0665","\u0666","\u0667","\u0668","\u0669"],t.s)
B.a9=s(["\u0635\u0648\u0631","\u0634\u0627\u0634","\u0648\u0627\u0636\u062d","\u0645\u0642\u0644\u0648\u0628","\u062a\u0627\u0631\u064a\u062e","\u0641\u0631\u0639","\u0641\u0631\u0648\u0639","\u0633\u0644\u0633\u0644","\u062a\u0644\u0627\u0639\u0628","\u0634\u0637\u0628","\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","\u0628\u0648\u0646","\u0645\u0643\u0631\u0631","\u0643\u0645\u064a","\u0642\u0637\u0639"],t.s)
B.ab=s(["\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u062c\u0645\u0644\u0647 \u0645\u0627\u0631\u0643\u062a","\u0628\u064a\u062a \u0627\u0644\u062c\u0645\u0644\u0647","\u062e\u064a\u0631 \u0632\u0645\u0627\u0646","\u0647\u0627\u064a\u0628\u0631 \u0648\u0627\u0646","\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a","fatha..a","fathalla"],t.s)
B.bc=s([],t.d)
B.l=s([],t.c)
B.bd=s([],t.ce)
B.be=s([],t.n)
B.bf=s([],A.a3("D<dY>"))
B.bg=s([],t.dM)
B.f=s([],t.s)
B.ae=s([],A.a3("D<k?>"))
B.aj=s(["\u0639\u0628\u0648\u0631","\u0631\u062d\u0627\u0628","\u0633\u0645\u0648\u062d\u0647","\u0633\u062a\u0627\u0646\u0644\u064a","\u062c\u0627\u0631\u062f\u064a\u0646\u064a\u0627","\u0639\u062c\u0645\u064a","\u0645\u062d\u0644\u0647","\u062a\u062c\u0645\u0639","\u0627\u0643\u062a\u0648\u0628\u0631","\u0645\u0646\u0635\u0648\u0631\u0647","\u0634\u0628\u064a\u0646","\u0645\u0646\u062a\u0632\u0647","\u0645\u064a\u0627\u0645\u064a","\u062c\u0646\u0627\u0643\u0644\u064a\u0633"],t.s)
B.a3=s(["\u062f\u064a\u0641\u0627","diva","\u062f\u064a\u0641\u0627\u062a\u0648\u0644","divatol","\u0641\u064a\u0628\u0627","feba","\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643","maxel magic","\u0641\u0644\u0641\u064a\u062a\u0627","velveta","\u0643\u0644\u0648\u0631\u064a\u0644","clorel","\u0633\u0628\u064a\u062f","speed","\u062c\u0644\u0627\u0633\u064a","glassy","\u0631\u0627\u0628\u064a\u062f\u0648","rapido","\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633","super max"],t.s)
B.V=s(["\u0627\u062f\u0643\u0648","adco"],t.s)
B.aB=new A.ai(B.a3,B.V)
B.ag=s(["\u0643\u064a\u062a \u0643\u0627\u062a","kitkat","\u0646\u0633\u0643\u0627\u0641\u064a\u0647","\u0646\u0633\u0643\u0627\u0641\u064a\u0629","nescafe","\u0633\u064a\u0631\u064a\u0644\u0627\u0643","cerelac","\u0627\u0633 26","s 26","\u0646\u0633\u0643\u0648\u064a\u0643","nesquik","\u0645\u0627\u062c\u064a","maggi","\u0646\u064a\u062f\u0648","nido"],t.s)
B.ah=s(["\u0646\u0633\u062a\u0644\u0647","\u0646\u0633\u062a\u0644\u0629","nestle"],t.s)
B.az=new A.ai(B.ag,B.ah)
B.a1=s(["\u0633\u064a\u062c\u0646\u0627\u0644","signal","\u0643\u0644\u0648\u0633 \u0627\u0628","\u0643\u0644\u0648\u0633\u0627\u0628","closeup","\u0631\u064a\u0643\u0633\u0648\u0646\u0627","rexona","axe","\u062f\u0648\u0641","dove","\u0644\u0648\u0643\u0633","lux","\u0635\u0627\u0646\u0633\u064a\u0644\u0643","\u0635\u0646\u0633\u064a\u0644\u0643","sunsilk","\u0643\u0644\u064a\u0631","clear","\u062a\u0631\u064a\u0632\u064a\u0645\u064a","tresemme","\u0644\u0627\u064a\u0641 \u0628\u0648\u064a","\u0644\u0627\u064a\u0641\u0628\u0648\u064a","lifebuoy","\u0643\u0646\u0648\u0631","knorr","\u0644\u064a\u0628\u062a\u0648\u0646","lipton","\u0641\u0627\u0632\u0644\u064a\u0646","vaseline"],t.s)
B.a2=s(["\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631","unilever"],t.s)
B.aD=new A.ai(B.a1,B.a2)
B.af=s(["\u0645\u0648\u0644\u062a\u0648","molto","\u0647\u0648\u0647\u0648\u0632","hohos","\u062a\u0648\u064a\u0646\u0643\u064a\u0632","twinkies","\u0641\u0631\u064a\u0633\u0643\u0627","freska","\u0628\u064a\u0643 \u0631\u0648\u0644\u0632","\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633","\u0645\u064a\u0645\u064a\u0643\u0633","mimix","\u0627\u0648\u0646\u064a\u0631\u0648","oniro"],t.s)
B.aa=s(["\u0627\u064a\u062f\u064a\u062a\u0627","edita"],t.s)
B.aC=new A.ai(B.af,B.aa)
B.T=s(["\u0627\u0631\u064a\u0627\u0644","ariel","\u062a\u0627\u064a\u062f","tide","\u0628\u0648\u0646\u0643\u0633","bonux","\u062f\u0627\u0648\u0646\u064a","downy","\u0641\u064a\u0631\u064a","fairy","\u0628\u0627\u0645\u0628\u0631\u0632","pampers","\u0628\u0627\u0646\u062a\u064a\u0646","pantene","\u0647\u064a\u062f \u0627\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632","head shoulders","\u0627\u0648\u0644\u0648\u064a\u0632","always","\u062c\u064a\u0644\u064a\u062a","gillette"],t.s)
B.a_=s(["\u0628\u0631\u0648\u0643\u062a\u0631","p g"],t.s)
B.aA=new A.ai(B.T,B.a_)
B.U=s(["\u0639\u0627\u0641\u064a\u0647","afia","\u0647\u0646\u0627\u062f\u064a","hanadi","\u0645\u0643\u0631\u0648\u0646\u062a\u0648","macaronto"],t.s)
B.a8=s(["\u0635\u0627\u0641\u0648\u0644\u0627","savola"],t.s)
B.aF=new A.ai(B.U,B.a8)
B.ac=s(["\u0641\u0644\u0627\u0641\u064a","fluffy","\u0641\u0627\u064a\u0646 \u0643\u064a\u0631","fine care"],t.s)
B.S=s(["\u0641\u0627\u064a\u0646","fine"],t.s)
B.aG=new A.ai(B.ac,B.S)
B.a5=s(["\u0628\u064a\u062a\u064a","beyti","\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627","tropicana"],t.s)
B.W=s(["\u0627\u0644\u0645\u0631\u0627\u0639\u064a","almarai"],t.s)
B.aE=new A.ai(B.a5,B.W)
B.X=s(["\u062f\u0648\u0645\u062a\u064a","domty"],t.s)
B.ay=new A.ai(B.f,B.X)
B.ai=s(["\u0643\u0631\u0627\u0641\u062a","kraft"],t.s)
B.a6=s(["\u0647\u0627\u064a\u0646\u0632","heinz"],t.s)
B.aH=new A.ai(B.ai,B.a6)
B.Y=s(["\u0627\u0644\u062f\u0631\u0647","\u062f\u0631\u0647","dorra","durra","\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648","seyidoglu"],t.s)
B.a7=s(["\u0634\u0648\u0645\u0627\u0646","shoman","shouman"],t.s)
B.aw=new A.ai(B.Y,B.a7)
B.ad=s(["\u0643\u0644\u0648\u0631\u0643\u0633","clorox","\u0642\u0648\u062f\u064a","goody","\u0647\u0627\u0631\u0641\u0633\u062a","harvest","\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632","\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627","americana","\u062c\u0647\u064a\u0646\u0647","juhayna","\u0644\u0645\u0627\u0631","lamar","\u0627\u0644\u0636\u062d\u064a","\u0643\u0627\u062f\u0628\u0648\u0631\u064a","cadbury","\u0627\u0648\u0631\u064a\u0648","oreo"],t.s)
B.ax=new A.ai(B.ad,B.f)
B.ak=s([B.aB,B.az,B.aD,B.aC,B.aA,B.aF,B.aG,B.aE,B.ay,B.aH,B.aw,B.ax],A.a3("D<+brands,company(q<c>,q<c>)>"))
B.al=s(["\u0628\u062a\u062b\u0646\u064a","\u062c\u062d\u062e","\u062f\u0630","\u0631\u0632","\u0633\u0634","\u0635\u0636","\u0637\u0638","\u0639\u063a","\u0641\u0642"],t.s)
B.bh=new A.ci(B.u,[],A.a3("ci<c,c>"))
B.aI=new A.b2([8,12,13,14],A.a3("b2<b>"))
B.am={"\u0634\u0631\u0627\u0621":0,"\u0639\u0631\u0636":1,"\u0645\u0646":2,"\u0642\u0637\u0639\u0629":3,"\u0642\u0637\u0639":4,"\u0639\u0644\u0628\u0629":5,"\u0639\u0628\u0648\u0629":6,"\u0639\u062f\u062f":7,"\u0645\u0639":8,"\u0639\u0644\u0649":9,"\u0641\u064a":10,"\u0627\u0648":11,or:12,and:13,"\u0645\u0644":14,ml:15,"\u062c\u0631\u0627\u0645":16,"\u062c\u0645":17,g:18,gm:19,"\u0643\u064a\u0644\u0648":20,"\u0643\u062c\u0645":21,kg:22,"\u0627\u0633\u0646\u0627\u0646":23,"\u0623\u0633\u0646\u0627\u0646":24,"\u0633\u0646\u0627\u0646":25,"\u0645\u0639\u062c\u0648\u0646":26,"\u0641\u0631\u0634\u0627\u0629":27,"\u0639\u0646\u0627\u064a\u0629":28,"\u062d\u0631\u064a\u0645\u064a":29,"\u062d\u0631\u064a\u0645\u0649":30,"\u0631\u062c\u0627\u0644\u064a":31,"\u0631\u062c\u0627\u0644":32,"\u0646\u0633\u0627\u0626\u064a":33,"\u0646\u0633\u0627\u0626\u0649":34,"\u0628\u0646\u0627\u062a\u064a":35,"\u0627\u0637\u0641\u0627\u0644":36,"\u0623\u0637\u0641\u0627\u0644":37,"\u062c\u062f\u064a\u062f":38,"\u0642\u062f\u064a\u0645":39,"\u0634\u0643\u0644":40,"\u0627\u0648\u0646":41,"\u0623\u0648\u0646":42,on:43,"\u0645\u0632\u064a\u0644":44,"\u0639\u0631\u0642":45,"\u0645\u0646\u062a\u062c\u0627\u062a":46,"\u0645\u0646\u062a\u062c":47,"\u0635\u0646\u0641":48,"\u0627\u0635\u0646\u0627\u0641":49,"\u0623\u0635\u0646\u0627\u0641":50,"\u0628\u0627\u0631\u0643\u0648\u062f":51,"\u0628\u0627\u0631":52}
B.j=new A.ak(B.am,53,t.P)
B.an={"\u0627\u0633\u0648\u0627\u0642":0,"\u0633\u0648\u0642":1,"\u0641\u062a\u062d":2,"\u0627\u0644\u0644\u0647":3,"\u0644\u0644\u062c\u0645\u0644\u0647":4,"\u0643\u0627\u0631\u0641\u0648\u0631":5,"\u0633\u0628\u064a\u0646\u0633":6,"\u0632\u0647\u0631\u0627\u0646":7,"\u0643\u0627\u0632\u064a\u0648\u0646":8,"\u0628\u064a\u0645":9,"\u0647\u0627\u064a\u0628\u0631":10,"\u0633\u0648\u0628\u0631":11,"\u0645\u0627\u0631\u0643\u062a":12,"\u0633\u0644\u0633\u0644\u0647":13,"\u0641\u0631\u0639":14,"\u0645\u0641\u0631\u0639":15,fathalla:16,fatha:17,gomla:18,carrefour:19,spinneys:20,store:21,branch:22,pos:23}
B.aJ=new A.ak(B.an,24,t.P)
B.ar={"\u0627":0,"\u0648":1,"\u064a":2}
B.aK=new A.ak(B.ar,3,t.P)
B.ao={"\u062a\u0631\u064a\u0632\u064a\u0645\u064a":0,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627":1,"\u0627\u0643\u0633":2,"\u0643\u0644\u064a\u0631":3,"\u0635\u0646\u0633\u064a\u0644\u0643":4,"\u062f\u0648\u0641":5,"\u0644\u0648\u0643\u0633":6,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a":7,"\u0633\u064a\u062c\u0646\u0627\u0644":8,"\u0641\u0627\u0632\u0644\u064a\u0646":9,"\u0643\u0644\u0648\u0633 \u0627\u0628":10,"\u0643\u0644\u0648\u0633\u0627\u0628":11,"\u0627\u0644\u0636\u062d\u0649":12,"\u0627\u0644\u0636\u062d\u064a":13,"\u0627\u0644\u0635\u062d\u064a":14,"\u0627\u0644\u0635\u062d\u0649":15,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":16,"\u0627\u0644\u0645\u0631\u0627\u0639\u0649":17,almarai:18,"\u0634\u0648\u0645\u0627\u0646":19,shoman:20,shouman:21,"\u0627\u0644\u062f\u0631\u0647":22,"\u0627\u0644\u062f\u0631\u0629":23,"\u062f\u0631\u0647":24,"\u062f\u0631\u0629":25,dorra:26,"\u0647\u0627\u064a\u0646\u0632":27,heinz:28,"\u0642\u0648\u062f\u064a":29,"\u0642\u0648\u062f\u0649":30,goody:31,"\u0647\u0627\u0631\u0641\u0633\u062a":32,harvest:33,"\u0643\u064a\u062a \u0643\u0627\u062a":34,"\u0643\u064a\u062a":35,kitkat:36,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f":37,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f":38,"nescafe gold":39,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647":40,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629":41,nescafe:42,"\u062c\u0648\u0644\u062f":43,gold:44,"\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648":45,cappuccino:46,"\u0627\u0633\u0628\u0631\u0633\u0648":47,espresso:48,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643":49,cerelac:50,"\u0627\u063326":51,"\u0627\u0633-26":52,s26:53,"s-26":54,"\u0628\u0631\u0648\u062c\u0631\u0633":55,"\u0628\u0631\u0648\u0645\u064a\u0644":56,"\u0646\u0633\u0643\u0648\u064a\u0643":57,nesquik:58,"\u0646\u0633\u062a\u0644\u0647":59,"\u0646\u0633\u062a\u0644\u0629":60,"\u0646\u0633\u0644\u0647":61,nestle:62}
B.m=new A.ak(B.ao,63,t.P)
B.aq={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631":3,"\u062c":4,g:5,gm:6,gr:7,grm:8,"\u0645\u0644":9,ml:10,"\u0644\u062a\u0631":11,l:12}
B.w=new A.ak(B.aq,13,t.P)
B.ap={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631\u0627":3,"\u062c\u0631":4,"\u062c":5,g:6,gm:7,gr:8,grm:9,"\u0645\u0644":10,ml:11,"\u0644\u062a\u0631":12,l:13}
B.x=new A.ak(B.ap,14,t.P)
B.au={"\u0642":0,"\u0642\u0637\u0639":1,"\u0642\u0637\u0639\u0647":2}
B.o=new A.ak(B.au,3,t.P)
B.y=new A.b2(["6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.r)
B.z=new A.b2(["6221155611154","6221155611093"],t.r)
B.av={"\u0646\u0633\u062a\u0644\u0647":0,"\u0646\u0633\u062a\u0644\u0629":1,"\u0646\u0633\u0644\u0647":2,nestle:3,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631":4,unilever:5,"\u0627\u0644\u0636\u062d\u0649":6,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":7,almarai:8,"\u0647\u0627\u064a\u0646\u0632":9,heinz:10}
B.A=new A.ak(B.av,11,t.P)
B.as={"\u0645\u0635\u0631\u064a":0,"\u0645\u0635\u0631\u0649":1,"\u0641\u0627\u062e\u0631":2,"\u0645\u0645\u062a\u0627\u0632":3,"\u0633\u0627\u062f\u0629":4,"\u0633\u0627\u062f\u0647":5,"\u0637\u0628\u064a\u0639\u064a":6,"\u0637\u0628\u064a\u0639\u0649":7,"\u0627\u0635\u0644\u064a":8,"\u0627\u0635\u0644\u0649":9,"\u0646\u0642\u064a":10,"\u0646\u0642\u0649":11,"\u0639\u0627\u062f\u064a":12,"\u0639\u0627\u062f\u0649":13,"\u0627\u0628\u064a\u0636":14,"\u0628\u0644\u062f\u064a":15,"\u0628\u0644\u062f\u0649":16}
B.B=new A.ak(B.as,17,t.P)
B.aL=new A.b2(["6221155611154","6221155611093","6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.r)
B.at={"\u0645\u064a\u0646\u064a":0,"\u0645\u064a\u0646\u064a\u0632":1}
B.aM=new A.ak(B.at,2,t.P)
B.aN=A.aS("tb")
B.aO=A.aS("tc")
B.aP=A.aS("oI")
B.aQ=A.aS("oJ")
B.aR=A.aS("oM")
B.aS=A.aS("oN")
B.aT=A.aS("oO")
B.aU=A.aS("k")
B.aV=A.aS("pZ")
B.aW=A.aS("q_")
B.aX=A.aS("q0")
B.aY=A.aS("q1")
B.aZ=new A.O(B.e,A.rl(),t.ek)
B.b_=new A.O(B.e,A.rh(),A.a3("O<aP(m,B,m,ar,~(aP))>"))
B.b0=new A.O(B.e,A.rp(),A.a3("O<0^(1^)(m,B,m,0^(1^))<k?,k?>>"))
B.b1=new A.O(B.e,A.ri(),A.a3("O<aP(m,B,m,ar,~())>"))
B.b2=new A.O(B.e,A.rj(),A.a3("O<aq?(m,B,m,k,ae?)>"))
B.b3=new A.O(B.e,A.rk(),A.a3("O<m(m,B,m,e6?,K<k?,k?>?)>"))
B.b4=new A.O(B.e,A.rm(),A.a3("O<~(m,B,m,c)>"))
B.b5=new A.O(B.e,A.ro(),A.a3("O<0^()(m,B,m,0^())<k?>>"))
B.b6=new A.O(B.e,A.rq(),A.a3("O<0^(m,B,m,0^())<k?>>"))
B.b7=new A.O(B.e,A.rr(),A.a3("O<0^(m,B,m,0^(1^,2^),1^,2^)<k?,k?,k?>>"))
B.b8=new A.O(B.e,A.rs(),A.a3("O<0^(m,B,m,0^(1^),1^)<k?,k?>>"))
B.b9=new A.O(B.e,A.rt(),A.a3("O<~(m,B,m,~())>"))
B.ba=new A.O(B.e,A.rn(),A.a3("O<0^(1^,2^)(m,B,m,0^(1^,2^))<k?,k?,k?>>"))
B.bb=new A.ep(null,null,null,null,null,null,null,null,null,null,null,null,null)})();(function staticFields(){$.k7=null
$.aE=A.f([],A.a3("D<k>"))
$.mr=null
$.fy=0
$.dV=A.qV()
$.lZ=null
$.lY=null
$.nt=null
$.no=null
$.nx=null
$.kx=null
$.kB=null
$.lG=null
$.kb=A.f([],A.a3("D<q<k>?>"))
$.ca=null
$.dc=null
$.dd=null
$.lA=!1
$.R=B.e
$.kc=null
$.fC=A.Y(t.N,t.ax)
$.h6=null
$.hK=function(){var s=t.N
return A.Y(s,s)}()
$.i_=A.Y(t.N,t.C)
$.kX=function(){var s=t.N
return A.Y(s,s)}()})();(function lazyInitializers(){var s=hunkHelpers.lazyFinal
s($,"tj","nE",()=>A.ns("_$dart_dartClosure"))
s($,"ti","kR",()=>A.ns("_$dart_dartClosure_dartJSInterop"))
s($,"tK","nY",()=>A.f([new J.dE()],A.a3("D<cH>")))
s($,"tv","nL",()=>A.b8(A.jO({
toString:function(){return"$receiver$"}})))
s($,"tw","nM",()=>A.b8(A.jO({$method$:null,
toString:function(){return"$receiver$"}})))
s($,"tx","nN",()=>A.b8(A.jO(null)))
s($,"ty","nO",()=>A.b8(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"tB","nR",()=>A.b8(A.jO(void 0)))
s($,"tC","nS",()=>A.b8(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"tA","nQ",()=>A.b8(A.mP(null)))
s($,"tz","nP",()=>A.b8(function(){try{null.$method$}catch(r){return r.message}}()))
s($,"tE","nU",()=>A.b8(A.mP(void 0)))
s($,"tD","nT",()=>A.b8(function(){try{(void 0).$method$}catch(r){return r.message}}()))
s($,"tF","lN",()=>A.q2())
s($,"tH","kT",()=>A.lJ(B.aU))
s($,"tt","kS",()=>{A.p3()
return $.fy})
s($,"tI","nW",()=>Symbol("jsBoxedDartObjectProperty"))
s($,"tQ","o2",()=>{var r="\u0643\u064a\u062a \u0643\u0627\u062a (KitKat)",q="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f (Nescafe Gold)",p="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 (Nescafe)",o="\u0633\u064a\u0631\u064a\u0644\u0627\u0643 (Cerelac)",n="\u0646\u0633\u0643\u0648\u064a\u0643 (Nesquik)",m="\u062f\u064a\u0641\u0627\u062a\u0648\u0644 (Divatol)",l="\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643 (Maxel Magic)",k="\u0641\u0644\u0641\u064a\u062a\u0627 (Velveta)",j="\u0633\u064a\u062f \u0645\u0646\u0638\u0641 (Speed / Sayed)",i="\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633 (Super Max)",h="\u0643\u0644\u0648\u0633 \u0627\u0628 (Closeup)",g="\u0631\u064a\u0643\u0633\u0648\u0646\u0627 (Rexona)",f="\u0635\u0627\u0646\u0633\u064a\u0644\u0643 (Sunsilk)",e="\u062a\u0631\u064a\u0632\u064a\u0645\u064a (Tresemme)",d="\u0644\u0627\u064a\u0641 \u0628\u0648\u064a (Lifebuoy)",c="\u062a\u0648\u064a\u0646\u0643\u064a\u0632 (Twinkies)",b="\u0628\u064a\u0643 \u0631\u0648\u0644\u0632 (Bake Rolz)",a="\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633 (Bake Stix)",a0="\u0628\u0627\u0645\u0628\u0631\u0632 (Pampers)",a1="\u0628\u0627\u0646\u062a\u064a\u0646 (Pantene)",a2="\u0647\u064a\u062f \u0622\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632 (Head & Shoulders)",a3="\u062c\u064a\u0644\u064a\u062a (Gillette)",a4="\u0623\u0648\u0631\u0627\u0644 \u0628\u064a (Oral-B)",a5="\u0627\u0644\u0645\u0644\u0643\u0629 (El Maleka)",a6="\u0627\u0644\u0645\u0637\u0628\u062e (El Matbakh)",a7="\u0645\u0643\u0631\u0648\u0646\u062a\u0648 (Macaronto)",a8="\u0628\u064a\u0628\u064a \u0641\u0627\u064a\u0646 (Baby Fine)",a9="\u0641\u0627\u064a\u0646 \u0643\u064a\u0631 (Fine Care)",b0="\u0627\u0644\u0645\u0631\u0627\u0639\u064a (Almarai)",b1="\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627 (Tropicana)",b2="\u062f\u0648\u0645\u062a\u064a \u0628\u0644\u0633 (Domty Plus)",b3="\u062f\u0648\u0645\u062a\u064a \u0633\u0627\u0646\u062f\u0648\u062a\u0634 (Domty Sandwich)",b4="\u0627\u0644\u062f\u0631\u0629 (Al-Durra)",b5="\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648 (Seyidoglu)",b6=t.s
return A.bi(["\u0646\u0633\u062a\u0644\u0647",A.f([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"nestle",A.f([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"\u0627\u062f\u0643\u0648",A.f(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"adco",A.f(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631",A.f(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"unilever",A.f(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"\u0625\u064a\u062f\u064a\u062a\u0627",A.f(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"edita",A.f(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"\u0628\u0631\u0648\u0643\u062a\u0631",A.f(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"p&g",A.f(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"\u0635\u0627\u0641\u0648\u0644\u0627",A.f(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"savola",A.f(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"\u0641\u0627\u064a\u0646",A.f(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"fine",A.f(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"\u0627\u0644\u0645\u0631\u0627\u0639\u064a",A.f([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"almarai",A.f([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"\u062f\u0648\u0645\u062a\u064a",A.f(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"domty",A.f(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"\u0647\u0627\u064a\u0646\u0632",A.f(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"heinz",A.f(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"\u0634\u0648\u0645\u0627\u0646",A.f(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"shoman",A.f(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"\u0627\u0644\u062f\u0631\u0629",A.f([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6),"dorra",A.f([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6)],t.N,t.h)})
s($,"tp","nI",()=>A.e("(\\d{2,4})\\s*(\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml|\u062c\u0631\u0627\u0645|g|\u0644\u062a\u0631|l)\\b",!0,!1))
s($,"tq","nJ",()=>A.e("\\b(1000|900|750|700|650|600|550|450|400|360|350|250|220|200|190|180|150)\\b",!0,!1))
s($,"to","lM",()=>new A.k())
s($,"tl","nG",()=>A.e("^(\\d+)[.,](\\d{2})$",!0,!1))
s($,"tm","nH",()=>A.e("^\\d{4,7}$",!0,!1))
s($,"tk","nF",()=>A.e("^(.*[^\\d.,\\s])\\s*?(\\d+)(?:[.,](\\d{2}))?$",!0,!1))
s($,"tg","a_",()=>A.e("\\d",!0,!1))
s($,"td","nB",()=>A.e("\\d+(?:\\.\\d+)?",!0,!1))
s($,"th","nD",()=>A.e("^(\\d+(?:\\.\\d+)?)([^\\d.]*)$",!0,!1))
s($,"te","nC",()=>A.e("^\\d+$",!0,!1))
s($,"tf","lL",()=>A.e("\\d\\s*\u0642\\s*\\+",!0,!1))
s($,"tL","nZ",()=>{var r,q,p=t.S
p=A.Y(p,p)
for(r=0;r<9;)for(q=A.mc(B.al[r]),q=q.gu(q),++r;q.l();)p.q(0,q.gp(),r)
return p})
s($,"tJ","nX",()=>A.e("^(\\d+)([^\\d]*)$",!0,!1))
s($,"tP","cf",()=>{var r=A.mc("\u0627\u0648\u064a\u0647")
return r.dJ(r)})
s($,"tM","o_",()=>A.e("([0-9\u0660-\u0669]\\s*(?:\u0642|\u0642\u0637\u0639|\u0642\u0637\u0639\u0629|\u0642\u0637\u0639\u0647))\\s+[1-9\u0661-\u0669]\\s*$",!0,!1))
s($,"tr","nK",()=>A.e("\\p{L}",!0,!0))
s($,"tO","o1",()=>A.e("^\\d{12}$",!0,!1))
s($,"tG","nV",()=>A.e("^\\d{13}$",!0,!1))
s($,"tN","o0",()=>A.e("(?:^|\\s)(\\d{1,2}):(\\d{2})(?::\\d{2})?\\s*(am|pm|a\\.m\\.|p\\.m\\.|\u0635|\u0645)?$",!0,!1))})();(function nativeSupport(){!function(){var s=function(a){var m={}
m[a]=1
return Object.keys(hunkHelpers.convertToFastObject(m))[0]}
v.getIsolateTag=function(a){return s("___dart_"+a+v.isolateTag)}
var r="___dart_isolate_tags_"
var q=Object[r]||(Object[r]=Object.create(null))
var p="_ZxYxX"
for(var o=0;;o++){var n=s(p+"_"+o+"_")
if(!(n in q)){q[n]=1
v.isolateTag=n
break}}v.dispatchPropertyName=v.getIsolateTag("dispatch_record")}()
hunkHelpers.setOrUpdateInterceptorsByTag({ArrayBuffer:A.bY,SharedArrayBuffer:A.bY,ArrayBufferView:A.cv,DataView:A.dJ,Float32Array:A.dK,Float64Array:A.dL,Int16Array:A.dM,Int32Array:A.dN,Int8Array:A.dO,Uint16Array:A.dP,Uint32Array:A.dQ,Uint8ClampedArray:A.cw,CanvasPixelArray:A.cw,Uint8Array:A.dR})
hunkHelpers.setOrUpdateLeafTags({ArrayBuffer:true,SharedArrayBuffer:true,ArrayBufferView:false,DataView:true,Float32Array:true,Float64Array:true,Int16Array:true,Int32Array:true,Int8Array:true,Uint16Array:true,Uint32Array:true,Uint8ClampedArray:true,CanvasPixelArray:true,Uint8Array:false})
A.bZ.$nativeSuperclassTag="ArrayBufferView"
A.cS.$nativeSuperclassTag="ArrayBufferView"
A.cT.$nativeSuperclassTag="ArrayBufferView"
A.ct.$nativeSuperclassTag="ArrayBufferView"
A.cU.$nativeSuperclassTag="ArrayBufferView"
A.cV.$nativeSuperclassTag="ArrayBufferView"
A.cu.$nativeSuperclassTag="ArrayBufferView"})()
Function.prototype.$1=function(a){return this(a)}
Function.prototype.$2=function(a,b){return this(a,b)}
Function.prototype.$0=function(){return this()}
Function.prototype.$1$1=function(a){return this(a)}
Function.prototype.$2$1=function(a){return this(a)}
Function.prototype.$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$2$2=function(a,b){return this(a,b)}
Function.prototype.$3$1=function(a){return this(a)}
Function.prototype.$3$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$2$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$6=function(a,b,c,d,e,f){return this(a,b,c,d,e,f)}
Function.prototype.$2$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$2=function(a,b){return this(a,b)}
Function.prototype.$1$0=function(){return this()}
convertAllToFastObject(w)
convertToFastObject($);(function(a){if(typeof document==="undefined"){a(null)
return}if(typeof document.currentScript!="undefined"){a(document.currentScript)
return}var s=document.scripts
function onLoad(b){for(var q=0;q<s.length;++q){s[q].removeEventListener("load",onLoad,false)}a(b.target)}for(var r=0;r<s.length;++r){s[r].addEventListener("load",onLoad,false)}})(function(a){v.currentScript=a
var s=A.rU
if(typeof dartMainRunner==="function"){dartMainRunner(s,[])}else{s([])}})})()