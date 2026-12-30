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
if(a[b]!==s){A.tL(b)}a[b]=r}var q=a[b]
a[c]=function(){return q}
return q}}function makeConstList(a,b){if(b!=null)A.f(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var s=0;s<a.length;++s){convertToFastObject(a[s])}}var y=0
function instanceTearOffGetter(a,b){var s=null
return a?function(c){if(s===null)s=A.lU(b)
return new s(c,this)}:function(){if(s===null)s=A.lU(b)
return new s(this,null)}}function staticTearOffGetter(a){var s=null
return function(){if(s===null)s=A.lU(a).prototype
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
lZ(a,b,c,d){return{i:a,p:b,e:c,x:d}},
lW(a){var s,r,q,p,o,n=a[v.dispatchPropertyName]
if(n==null)if($.lX==null){A.te()
n=a[v.dispatchPropertyName]}if(n!=null){s=n.p
if(!1===s)return n.i
if(!0===s)return a
r=Object.getPrototypeOf(a)
if(s===r)return n.i
if(n.e===r)throw A.i(A.n6("Return interceptor for "+A.j(s(a,n))))}q=a.constructor
if(q==null)p=null
else{o=$.kj
if(o==null)o=$.kj=v.getIsolateTag("_$dart_js")
p=q[o]}if(p!=null)return p
p=A.tk(a)
if(p!=null)return p
if(typeof a=="function")return B.O
s=Object.getPrototypeOf(a)
if(s==null)return B.w
if(s===Object.prototype)return B.w
if(typeof q=="function"){o=$.kj
if(o==null)o=$.kj=v.getIsolateTag("_$dart_js")
Object.defineProperty(q,o,{value:B.r,enumerable:false,writable:true,configurable:true})
return B.r}return B.r},
pd(a,b){if(a<0||a>4294967295)throw A.i(A.aj(a,0,4294967295,"length",null))
return J.pe(new Array(a),b)},
mz(a,b){if(a<0)throw A.i(A.bZ("Length must be a non-negative integer: "+a,null))
return A.f(new Array(a),b.i("E<0>"))},
pe(a,b){var s=A.f(a,b.i("E<0>"))
s.$flags=1
return s},
pf(a,b){var s=t.gb
return J.oq(s.a(a),s.a(b))},
mA(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
pg(a,b){var s,r
for(s=a.length;b<s;){r=a.charCodeAt(b)
if(r!==32&&r!==13&&!J.mA(r))break;++b}return b},
ph(a,b){var s,r,q
for(s=a.length;b>0;b=r){r=b-1
if(!(r<s))return A.a(a,r)
q=a.charCodeAt(r)
if(q!==32&&q!==13&&!J.mA(q))break}return b},
bU(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.ct.prototype
return J.dJ.prototype}if(typeof a=="string")return J.b7.prototype
if(a==null)return J.cu.prototype
if(typeof a=="boolean")return J.dI.prototype
if(Array.isArray(a))return J.E.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aw.prototype
if(typeof a=="symbol")return J.cw.prototype
if(typeof a=="bigint")return J.cv.prototype
return a}if(a instanceof A.k)return a
return J.lW(a)},
Y(a){if(typeof a=="string")return J.b7.prototype
if(a==null)return a
if(Array.isArray(a))return J.E.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aw.prototype
if(typeof a=="symbol")return J.cw.prototype
if(typeof a=="bigint")return J.cv.prototype
return a}if(a instanceof A.k)return a
return J.lW(a)},
a7(a){if(a==null)return a
if(Array.isArray(a))return J.E.prototype
if(typeof a!="object"){if(typeof a=="function")return J.aw.prototype
if(typeof a=="symbol")return J.cw.prototype
if(typeof a=="bigint")return J.cv.prototype
return a}if(a instanceof A.k)return a
return J.lW(a)},
t8(a){if(typeof a=="number")return J.c1.prototype
if(typeof a=="string")return J.b7.prototype
if(a==null)return a
if(!(a instanceof A.k))return J.bJ.prototype
return a},
cm(a){if(typeof a=="string")return J.b7.prototype
if(a==null)return a
if(!(a instanceof A.k))return J.bJ.prototype
return a},
L(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.bU(a).aj(a,b)},
ad(a,b){if(typeof b==="number")if(Array.isArray(a)||typeof a=="string"||A.th(a,a[v.dispatchPropertyName]))if(b>>>0===b&&b<a.length)return a[b]
return J.Y(a).j(a,b)},
oo(a,b){return J.a7(a).m(a,b)},
op(a,b){return J.a7(a).B(a,b)},
l7(a,b){return J.cm(a).aa(a,b)},
dq(a,b){return J.a7(a).v(a,b)},
oq(a,b){return J.t8(a).P(a,b)},
m4(a,b){return J.Y(a).h(a,b)},
m5(a,b){return J.a7(a).a_(a,b)},
or(a,b){return J.cm(a).a6(a,b)},
os(a,b,c,d){return J.a7(a).V(a,b,c,d)},
aW(a){return J.bU(a).gM(a)},
dr(a){return J.Y(a).gK(a)},
at(a){return J.Y(a).gS(a)},
F(a){return J.a7(a).gu(a)},
a1(a){return J.Y(a).gp(a)},
ot(a){return J.bU(a).gT(a)},
ou(a,b){return J.Y(a).bv(a,b)},
ov(a,b){return J.Y(a).b1(a,b)},
a9(a,b,c){return J.a7(a).ae(a,b,c)},
m6(a,b){return J.cm(a).a5(a,b)},
m7(a,b){return J.cm(a).D(a,b)},
m8(a,b){return J.cm(a).I(a,b)},
m9(a,b,c){return J.cm(a).J(a,b,c)},
o(a){return J.bU(a).t(a)},
ow(a){return J.cm(a).k(a)},
bX(a,b){return J.a7(a).X(a,b)},
ox(a,b){return J.a7(a).cB(a,b)},
dF:function dF(){},
dI:function dI(){},
cu:function cu(){},
Z:function Z(){},
bj:function bj(){},
dW:function dW(){},
bJ:function bJ(){},
aw:function aw(){},
cv:function cv(){},
cw:function cw(){},
E:function E(a){this.$ti=a},
dH:function dH(){},
fv:function fv(a){this.$ti=a},
bu:function bu(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
c1:function c1(){},
ct:function ct(){},
dJ:function dJ(){},
b7:function b7(){}},A={lj:function lj(){},
mD(a){return new A.cz("Field '"+a+"' has been assigned during initialization.")},
mt(a){return new A.bx(a)},
bl(a,b){a=a+b&536870911
a=a+((a&524287)<<10)&536870911
return a^a>>>6},
lG(a){a=a+((a&67108863)<<3)&536870911
a^=a>>>11
return a+((a&16383)<<15)&536870911},
bR(a,b,c){return a},
lY(a){var s,r
for(s=$.aJ.length,r=0;r<s;++r)if(a===$.aJ[r])return!0
return!1},
lF(a,b,c,d){A.cN(b,"start")
if(c!=null){A.cN(c,"end")
if(b>c)A.b2(A.aj(b,0,c,"start",null))}return new A.bI(a,b,c,d.i("bI<0>"))},
lp(a,b,c,d){if(t.gw.b(a))return new A.b5(a,b,c.i("@<0>").A(d).i("b5<1,2>"))
return new A.ba(a,b,c.i("@<0>").A(d).i("ba<1,2>"))},
dG(){return new A.c6("No element")},
pb(){return new A.c6("Too many elements")},
cz:function cz(a){this.a=a},
bx:function bx(a){this.a=a},
jR:function jR(){},
w:function w(){},
x:function x(){},
bI:function bI(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
aq:function aq(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ba:function ba(a,b,c){this.a=a
this.b=b
this.$ti=c},
b5:function b5(a,b,c){this.a=a
this.b=b
this.$ti=c},
cC:function cC(a,b,c){var _=this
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
bK:function bK(a,b,c){this.a=a
this.b=b
this.$ti=c},
jY:function jY(a,b,c){this.a=a
this.b=b
this.$ti=c},
cS:function cS(a,b,c){this.a=a
this.b=b
this.$ti=c},
jS:function jS(a,b,c){this.a=a
this.b=b
this.$ti=c},
cQ:function cQ(a,b,c){this.a=a
this.b=b
this.$ti=c},
bL:function bL(a,b){this.a=a
this.$ti=b},
cV:function cV(a,b){this.a=a
this.$ti=b},
W:function W(){},
bm:function bm(){},
c7:function c7(){},
en:function en(a){this.a=a},
cB:function cB(a,b){this.a=a
this.$ti=b},
mu(){throw A.i(A.aL("Cannot modify constant Set"))},
nU(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
th(a,b){var s
if(b!=null){s=b.x
if(s!=null)return s}return t.aU.b(a)},
j(a){var s
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
s=J.o(a)
return s},
cI(a){var s,r=$.mI
if(r==null)r=$.mI=Symbol("identityHashCode")
s=a[r]
if(s==null){s=Math.random()*0x3fffffff|0
a[r]=s}return s},
fH(a,b){var s,r=/^\s*[+-]?((0x[a-f0-9]+)|(\d+)|([a-z0-9]+))\s*$/i.exec(a)
if(r==null)return null
if(3>=r.length)return A.a(r,3)
s=r[3]
if(s!=null)return parseInt(a,10)
if(r[2]!=null)return parseInt(a,16)
return null},
lq(a){var s,r
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
s=parseFloat(a)
if(isNaN(s)){r=B.a.k(a)
if(r==="NaN"||r==="+NaN"||r==="-NaN")return s
return null}return s},
dX(a){var s,r,q,p
if(a instanceof A.k)return A.aI(A.aO(a),null)
s=J.bU(a)
if(s===B.N||s===B.P||t.ak.b(a)){r=B.t(a)
if(r!=="Object"&&r!=="")return r
q=a.constructor
if(typeof q=="function"){p=q.name
if(typeof p=="string"&&p!=="Object"&&p!=="")return p}}return A.aI(A.aO(a),null)},
mJ(a){var s,r,q
if(a==null||typeof a=="number"||A.kC(a))return J.o(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.bi)return a.t(0)
if(a instanceof A.aG)return a.cc(!0)
s=$.oi()
for(r=0;r<1;++r){q=s[r].dR(a)
if(q!=null)return q}return"Instance of '"+A.dX(a)+"'"},
pj(){return Date.now()},
pq(){var s,r
if($.fI!==0)return
$.fI=1000
if(typeof window=="undefined")return
s=window
if(s==null)return
if(!!s.dartUseDateNowForTicks)return
r=s.performance
if(r==null)return
if(typeof r.now!="function")return
$.fI=1e6
$.dY=new A.fG(r)},
mH(a){var s,r,q,p,o=a.length
if(o<=500)return String.fromCharCode.apply(null,a)
for(s="",r=0;r<o;r=q){q=r+500
p=q<o?q:o
s+=String.fromCharCode.apply(null,a.slice(r,p))}return s},
ps(a){var s,r,q,p=A.f([],t.Y)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.y)(a),++r){q=a[r]
if(!A.ex(q))throw A.i(A.dl(q))
if(q<=65535)B.b.m(p,q)
else if(q<=1114111){B.b.m(p,55296+(B.d.bm(q-65536,10)&1023))
B.b.m(p,56320+(q&1023))}else throw A.i(A.dl(q))}return A.mH(p)},
pr(a){var s,r,q
for(s=a.length,r=0;r<s;++r){q=a[r]
if(!A.ex(q))throw A.i(A.dl(q))
if(q<0)throw A.i(A.dl(q))
if(q>65535)return A.ps(a)}return A.mH(a)},
a4(a){var s
if(0<=a){if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){s=a-65536
return String.fromCharCode((B.d.bm(s,10)|55296)>>>0,s&1023|56320)}}throw A.i(A.aj(a,0,1114111,null,null))},
mK(a,b,c,d,e,f,g,h,i){var s,r,q,p=b-1
if(0<=a&&a<100){a+=400
p-=4800}s=B.d.ak(h,1000)
g+=B.d.a1(h-s,1000)
r=i?Date.UTC(a,p,c,d,e,f,g):new Date(a,p,c,d,e,f,g).valueOf()
q=!0
if(!isNaN(r))if(!(r<-864e13))if(!(r>864e13))q=r===864e13&&s!==0
if(q)return null
return r},
ar(a){if(a.date===void 0)a.date=new Date(a.a)
return a.date},
ac(a){return a.c?A.ar(a).getUTCFullYear()+0:A.ar(a).getFullYear()+0},
aD(a){return a.c?A.ar(a).getUTCMonth()+1:A.ar(a).getMonth()+1},
aC(a){return a.c?A.ar(a).getUTCDate()+0:A.ar(a).getDate()+0},
pl(a){return a.c?A.ar(a).getUTCHours()+0:A.ar(a).getHours()+0},
pn(a){return a.c?A.ar(a).getUTCMinutes()+0:A.ar(a).getMinutes()+0},
po(a){return a.c?A.ar(a).getUTCSeconds()+0:A.ar(a).getSeconds()+0},
pm(a){return a.c?A.ar(a).getUTCMilliseconds()+0:A.ar(a).getMilliseconds()+0},
pp(a){return B.d.ak((a.c?A.ar(a).getUTCDay()+0:A.ar(a).getDay()+0)+6,7)+1},
pk(a){var s=a.$thrownJsError
if(s==null)return null
return A.br(s)},
lr(a,b){var s
if(a.$thrownJsError==null){s=new Error()
A.a8(a,s)
a.$thrownJsError=s
s.stack=b.t(0)}},
tc(a){throw A.i(A.dl(a))},
a(a,b){if(a==null)J.a1(a)
throw A.i(A.ey(a,b))},
ey(a,b){var s,r="index"
if(!A.ex(b))return new A.aX(!0,b,r,null)
s=J.a1(a)
if(b<0||b>=s)return A.fu(b,s,a,null,r)
return A.lC(b,r)},
dl(a){return new A.aX(!0,a,null,null)},
i(a){return A.a8(a,new Error())},
a8(a,b){var s
if(a==null)a=new A.bb()
b.dartException=a
s=A.tM
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:s})
b.name=""}else b.toString=s
return b},
tM(){return J.o(this.dartException)},
b2(a,b){throw A.a8(a,b==null?new Error():b)},
bW(a,b,c){var s
if(b==null)b=0
if(c==null)c=0
s=Error()
A.b2(A.qW(a,b,c),s)},
qW(a,b,c){var s,r,q,p,o,n,m,l,k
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
return new A.cU("'"+s+"': Cannot "+o+" "+l+k+n)},
y(a){throw A.i(A.aa(a))},
bc(a){var s,r,q,p,o,n
a=A.dp(a.replace(String({}),"$receiver$"))
s=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(s==null)s=A.f([],t.s)
r=s.indexOf("\\$arguments\\$")
q=s.indexOf("\\$argumentsExpr\\$")
p=s.indexOf("\\$expr\\$")
o=s.indexOf("\\$method\\$")
n=s.indexOf("\\$receiver\\$")
return new A.jZ(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),r,q,p,o,n)},
k_(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(s){return s.message}}(a)},
n5(a){return function($expr$){try{$expr$.$method$}catch(s){return s.message}}(a)},
lk(a,b){var s=b==null,r=s?null:b.method
return new A.dK(a,r,s?null:b.receiver)},
b3(a){var s
if(a==null)return new A.fF(a)
if(a instanceof A.cs){s=a.a
return A.bt(a,s==null?A.b0(s):s)}if(typeof a!=="object")return a
if("dartException" in a)return A.bt(a,a.dartException)
return A.rC(a)},
bt(a,b){if(t.C.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
rC(a){var s,r,q,p,o,n,m,l,k,j,i,h,g
if(!("message" in a))return a
s=a.message
if("number" in a&&typeof a.number=="number"){r=a.number
q=r&65535
if((B.d.bm(r,16)&8191)===10)switch(q){case 438:return A.bt(a,A.lk(A.j(s)+" (Error "+q+")",null))
case 445:case 5007:A.j(s)
return A.bt(a,new A.cH())}}if(a instanceof TypeError){p=$.o4()
o=$.o5()
n=$.o6()
m=$.o7()
l=$.oa()
k=$.ob()
j=$.o9()
$.o8()
i=$.od()
h=$.oc()
g=p.a9(s)
if(g!=null)return A.bt(a,A.lk(A.h(s),g))
else{g=o.a9(s)
if(g!=null){g.method="call"
return A.bt(a,A.lk(A.h(s),g))}else if(n.a9(s)!=null||m.a9(s)!=null||l.a9(s)!=null||k.a9(s)!=null||j.a9(s)!=null||m.a9(s)!=null||i.a9(s)!=null||h.a9(s)!=null){A.h(s)
return A.bt(a,new A.cH())}}return A.bt(a,new A.ea(typeof s=="string"?s:""))}if(a instanceof RangeError){if(typeof s=="string"&&s.indexOf("call stack")!==-1)return new A.cR()
s=function(b){try{return String(b)}catch(f){}return null}(a)
return A.bt(a,new A.aX(!1,null,null,typeof s=="string"?s.replace(/^RangeError:\s*/,""):s))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof s=="string"&&s==="too much recursion")return new A.cR()
return a},
br(a){var s
if(a instanceof A.cs)return a.b
if(a==null)return new A.d7(a)
s=a.$cachedTrace
if(s!=null)return s
s=new A.d7(a)
if(typeof a==="object")a.$cachedTrace=s
return s},
m_(a){if(a==null)return J.aW(a)
if(typeof a=="object")return A.cI(a)
return J.aW(a)},
t_(a){if(typeof a=="number")return B.c.gM(a)
if(a instanceof A.et)return A.cI(a)
if(a instanceof A.aG)return a.gM(a)
return A.m_(a)},
t6(a,b){var s,r,q,p=a.length
for(s=0;s<p;s=q){r=s+1
q=r+1
b.q(0,a[s],a[r])}return b},
t7(a,b){var s,r=a.length
for(s=0;s<r;++s)b.m(0,a[s])
return b},
r6(a,b,c,d,e,f){t.Z.a(a)
switch(A.al(b)){case 0:return a.$0()
case 1:return a.$1(c)
case 2:return a.$2(c,d)
case 3:return a.$3(c,d,e)
case 4:return a.$4(c,d,e,f)}throw A.i(new A.k7("Unsupported number of arguments for wrapped closure"))},
bS(a,b){var s=a.$identity
if(!!s)return s
s=A.t0(a,b)
a.$identity=s
return s},
t0(a,b){var s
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
return function(c,d,e){return function(f,g,h,i){return e(c,d,f,g,h,i)}}(a,b,A.r6)},
oZ(a2){var s,r,q,p,o,n,m,l,k,j,i=a2.co,h=a2.iS,g=a2.iI,f=a2.nDA,e=a2.aI,d=a2.fs,c=a2.cs,b=d[0],a=c[0],a0=i[b],a1=a2.fT
a1.toString
s=h?Object.create(new A.e5().constructor.prototype):Object.create(new A.c_(null,null).constructor.prototype)
s.$initialize=s.constructor
r=h?function static_tear_off(){this.$initialize()}:function tear_off(a3,a4){this.$initialize(a3,a4)}
s.constructor=r
r.prototype=s
s.$_name=b
s.$_target=a0
q=!h
if(q)p=A.ms(b,a0,g,f)
else{s.$static_name=b
p=a0}s.$S=A.oV(a1,h,g)
s[a]=p
for(o=p,n=1;n<d.length;++n){m=d[n]
if(typeof m=="string"){l=i[m]
k=m
m=l}else k=""
j=c[n]
if(j!=null){if(q)m=A.ms(k,m,g,f)
s[j]=m}if(n===e)o=m}s.$C=o
s.$R=a2.rC
s.$D=a2.dV
return r},
oV(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.i("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.oz)}throw A.i("Error in functionType of tearoff")},
oW(a,b,c,d){var s=A.mg
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,s)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,s)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,s)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,s)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,s)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,s)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,s)}},
ms(a,b,c,d){if(c)return A.oY(a,b,d)
return A.oW(b.length,d,a,b)},
oX(a,b,c,d){var s=A.mg,r=A.oA
switch(b?-1:a){case 0:throw A.i(new A.e4("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,r,s)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,r,s)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,r,s)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,r,s)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,r,s)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,r,s)
default:return function(e,f,g){return function(){var q=[g(this)]
Array.prototype.push.apply(q,arguments)
return e.apply(f(this),q)}}(d,r,s)}},
oY(a,b,c){var s,r
if($.me==null)$.me=A.md("interceptor")
if($.mf==null)$.mf=A.md("receiver")
s=b.length
r=A.oX(s,c,a,b)
return r},
lU(a){return A.oZ(a)},
oz(a,b){return A.dd(v.typeUniverse,A.aO(a.a),b)},
mg(a){return a.a},
oA(a){return a.b},
md(a){var s,r,q,p=new A.c_("receiver","interceptor"),o=Object.getOwnPropertyNames(p)
o.$flags=1
s=o
for(o=s.length,r=0;r<o;++r){q=s[r]
if(p[q]===a)return q}throw A.i(A.bZ("Field name "+a+" not found.",null))},
nL(a){return v.getIsolateTag(a)},
tk(a){var s,r,q,p,o,n=A.h($.nM.$1(a)),m=$.kO[n]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.kS[n]
if(s!=null)return s
r=v.interceptorsByTag[n]
if(r==null){q=A.lO($.nH.$2(a,n))
if(q!=null){m=$.kO[q]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.kS[q]
if(s!=null)return s
r=v.interceptorsByTag[q]
n=q}}if(r==null)return null
s=r.prototype
p=n[0]
if(p==="!"){m=A.kW(s)
$.kO[n]=m
Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}if(p==="~"){$.kS[n]=s
return s}if(p==="-"){o=A.kW(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}if(p==="+")return A.nO(a,s)
if(p==="*")throw A.i(A.n6(n))
if(v.leafTags[n]===true){o=A.kW(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}else return A.nO(a,s)},
nO(a,b){var s=Object.getPrototypeOf(a)
Object.defineProperty(s,v.dispatchPropertyName,{value:J.lZ(b,s,null,null),enumerable:false,writable:true,configurable:true})
return b},
kW(a){return J.lZ(a,!1,null,!!a.$iaA)},
tn(a,b,c){var s=b.prototype
if(v.leafTags[a]===true)return A.kW(s)
else return J.lZ(s,c,null,null)},
te(){if(!0===$.lX)return
$.lX=!0
A.tf()},
tf(){var s,r,q,p,o,n,m,l
$.kO=Object.create(null)
$.kS=Object.create(null)
A.td()
s=v.interceptorsByTag
r=Object.getOwnPropertyNames(s)
if(typeof window!="undefined"){window
q=function(){}
for(p=0;p<r.length;++p){o=r[p]
n=$.nQ.$1(o)
if(n!=null){m=A.tn(o,s[o],n)
if(m!=null){Object.defineProperty(n,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
q.prototype=n}}}}for(p=0;p<r.length;++p){o=r[p]
if(/^[A-Za-z_]/.test(o)){l=s[o]
s["!"+o]=l
s["~"+o]=l
s["-"+o]=l
s["+"+o]=l
s["*"+o]=l}}},
td(){var s,r,q,p,o,n,m=B.D()
m=A.cl(B.E,A.cl(B.F,A.cl(B.u,A.cl(B.u,A.cl(B.G,A.cl(B.H,A.cl(B.I(B.t),m)))))))
if(typeof dartNativeDispatchHooksTransformer!="undefined"){s=dartNativeDispatchHooksTransformer
if(typeof s=="function")s=[s]
if(Array.isArray(s))for(r=0;r<s.length;++r){q=s[r]
if(typeof q=="function")m=q(m)||m}}p=m.getTag
o=m.getUnknownTag
n=m.prototypeForTag
$.nM=new A.kP(p)
$.nH=new A.kQ(o)
$.nQ=new A.kR(n)},
cl(a,b){return a(b)||b},
t2(a,b){var s=b.length,r=v.rttc[""+s+";"+a]
if(r==null)return null
if(s===0)return r
if(s===r.length)return r.apply(null,b)
return r(b)},
mB(a,b,c,d,e,f){var s=b?"m":"",r=c?"":"i",q=d?"u":"",p=e?"s":"",o=function(g,h){try{return new RegExp(g,h)}catch(n){return n}}(a,s+r+q+p+f)
if(o instanceof RegExp)return o
throw A.i(A.fp("Illegal RegExp pattern ("+String(o)+")",a))},
O(a,b,c){var s
if(typeof b=="string")return a.indexOf(b,c)>=0
else if(b instanceof A.bA){s=B.a.I(a,c)
return b.b.test(s)}else return!J.l7(b,B.a.I(a,c)).gK(0)},
nK(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
dp(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
p(a,b,c){var s
if(typeof b=="string")return A.tJ(a,b,c)
if(b instanceof A.bA){s=b.gbY()
s.lastIndex=0
return a.replace(s,A.nK(c))}return A.tI(a,b,c)},
tI(a,b,c){var s,r,q,p
for(s=J.l7(b,a),s=s.gu(s),r=0,q="";s.l();){p=s.gn()
q=q+a.substring(r,p.gba())+c
r=p.gaK()}s=q+a.substring(r)
return s.charCodeAt(0)==0?s:s},
tJ(a,b,c){var s,r,q
if(b===""){if(a==="")return c
s=a.length
for(r=c,q=0;q<s;++q)r=r+a[q]+c
return r.charCodeAt(0)==0?r:r}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.dp(b),"g"),A.nK(c))},
nG(a){return a},
aK(a,b,c,d){var s,r,q,p,o,n,m
for(s=b.aa(0,a),s=new A.c9(s.a,s.b,s.c),r=t.e,q=0,p="";s.l();){o=s.d
if(o==null)o=r.a(o)
n=o.b
m=n.index
p=p+A.j(A.nG(B.a.J(a,q,m)))+A.j(c.$1(o))
q=m+n[0].length}s=p+A.j(A.nG(B.a.I(a,q)))
return s.charCodeAt(0)==0?s:s},
tK(a,b,c,d){var s,r,q=b.aY(0,a,d),p=new A.c9(q.a,q.b,q.c)
if(!p.l())return a
s=p.d
if(s==null)s=t.e.a(s)
r=A.j(c.$1(s))
return B.a.dN(a,s.b.index,s.gaK(),r)},
aU:function aU(a,b){this.a=a
this.b=b},
d4:function d4(a,b){this.a=a
this.b=b},
ak:function ak(a,b){this.a=a
this.b=b},
cb:function cb(a,b){this.a=a
this.b=b},
d5:function d5(a,b){this.a=a
this.b=b},
bg:function bg(a,b){this.a=a
this.b=b},
cr:function cr(){},
by:function by(a,b,c){this.a=a
this.b=b
this.$ti=c},
bN:function bN(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
c0:function c0(){},
an:function an(a,b,c){this.a=a
this.b=b
this.$ti=c},
b6:function b6(a,b){this.a=a
this.$ti=b},
fG:function fG(a){this.a=a},
cP:function cP(){},
jZ:function jZ(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
cH:function cH(){},
dK:function dK(a,b,c){this.a=a
this.b=b
this.c=c},
ea:function ea(a){this.a=a},
fF:function fF(a){this.a=a},
cs:function cs(a,b){this.a=a
this.b=b},
d7:function d7(a){this.a=a
this.b=null},
bi:function bi(){},
dw:function dw(){},
dx:function dx(){},
e8:function e8(){},
e5:function e5(){},
c_:function c_(a,b){this.a=a
this.b=b},
e4:function e4(a){this.a=a},
aP:function aP(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
fw:function fw(a){this.a=a},
fA:function fA(a,b){this.a=a
this.b=b
this.c=null},
aQ:function aQ(a,b){this.a=a
this.$ti=b},
b9:function b9(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
af:function af(a,b){this.a=a
this.$ti=b},
ax:function ax(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
a3:function a3(a,b){this.a=a
this.$ti=b},
b8:function b8(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
cx:function cx(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
kP:function kP(a){this.a=a},
kQ:function kQ(a){this.a=a},
kR:function kR(a){this.a=a},
aG:function aG(){},
aT:function aT(){},
bA:function bA(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
d_:function d_(a){this.b=a},
ec:function ec(a,b,c){this.a=a
this.b=b
this.c=c},
c9:function c9(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
e7:function e7(a,b){this.a=a
this.c=b},
eq:function eq(a,b,c){this.a=a
this.b=b
this.c=c},
er:function er(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
tL(a){throw A.a8(A.mD(a),new Error())},
nT(){throw A.a8(A.mD(""),new Error())},
qs(a){var s=new A.ki(a)
return s.b=s},
ki:function ki(a){this.b=null
this.c=a},
bh(a,b,c){if(a>>>0!==a||a>=c)throw A.i(A.ey(b,a))},
c2:function c2(){},
cF:function cF(){},
dM:function dM(){},
c3:function c3(){},
cD:function cD(){},
cE:function cE(){},
dN:function dN(){},
dO:function dO(){},
dP:function dP(){},
dQ:function dQ(){},
dR:function dR(){},
dS:function dS(){},
dT:function dT(){},
cG:function cG(){},
dU:function dU(){},
d0:function d0(){},
d1:function d1(){},
d2:function d2(){},
d3:function d3(){},
lD(a,b){var s=b.c
return s==null?b.c=A.db(a,"ao",[b.x]):s},
mX(a){var s=a.w
if(s===6||s===7)return A.mX(a.x)
return s===11||s===12},
qc(a){return a.as},
a2(a){return A.ku(v.typeUniverse,a,!1)},
bQ(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=a2.w
switch(a0){case 5:case 1:case 2:case 3:case 4:return a2
case 6:s=a2.x
r=A.bQ(a1,s,a3,a4)
if(r===s)return a2
return A.nh(a1,r,!0)
case 7:s=a2.x
r=A.bQ(a1,s,a3,a4)
if(r===s)return a2
return A.ng(a1,r,!0)
case 8:q=a2.y
p=A.cj(a1,q,a3,a4)
if(p===q)return a2
return A.db(a1,a2.x,p)
case 9:o=a2.x
n=A.bQ(a1,o,a3,a4)
m=a2.y
l=A.cj(a1,m,a3,a4)
if(n===o&&l===m)return a2
return A.lL(a1,n,l)
case 10:k=a2.x
j=a2.y
i=A.cj(a1,j,a3,a4)
if(i===j)return a2
return A.ni(a1,k,i)
case 11:h=a2.x
g=A.bQ(a1,h,a3,a4)
f=a2.y
e=A.rz(a1,f,a3,a4)
if(g===h&&e===f)return a2
return A.nf(a1,g,e)
case 12:d=a2.y
a4+=d.length
c=A.cj(a1,d,a3,a4)
o=a2.x
n=A.bQ(a1,o,a3,a4)
if(c===d&&n===o)return a2
return A.lM(a1,n,c,!0)
case 13:b=a2.x
if(b<a4)return a2
a=a3[b-a4]
if(a==null)return a2
return a
default:throw A.i(A.dt("Attempted to substitute unexpected RTI kind "+a0))}},
cj(a,b,c,d){var s,r,q,p,o=b.length,n=A.kv(o)
for(s=!1,r=0;r<o;++r){q=b[r]
p=A.bQ(a,q,c,d)
if(p!==q)s=!0
n[r]=p}return s?n:b},
rA(a,b,c,d){var s,r,q,p,o,n,m=b.length,l=A.kv(m)
for(s=!1,r=0;r<m;r+=3){q=b[r]
p=b[r+1]
o=b[r+2]
n=A.bQ(a,o,c,d)
if(n!==o)s=!0
l.splice(r,3,q,p,n)}return s?l:b},
rz(a,b,c,d){var s,r=b.a,q=A.cj(a,r,c,d),p=b.b,o=A.cj(a,p,c,d),n=b.c,m=A.rA(a,n,c,d)
if(q===r&&o===p&&m===n)return b
s=new A.ej()
s.a=q
s.b=o
s.c=m
return s},
f(a,b){a[v.arrayRti]=b
return a},
nJ(a){var s=a.$S
if(s!=null){if(typeof s=="number")return A.ta(s)
return a.$S()}return null},
tg(a,b){var s
if(A.mX(b))if(a instanceof A.bi){s=A.nJ(a)
if(s!=null)return s}return A.aO(a)},
aO(a){if(a instanceof A.k)return A.r(a)
if(Array.isArray(a))return A.v(a)
return A.lQ(J.bU(a))},
v(a){var s=a[v.arrayRti],r=t.gn
if(s==null)return r
if(s.constructor!==r.constructor)return r
return s},
r(a){var s=a.$ti
return s!=null?s:A.lQ(a)},
lQ(a){var s=a.constructor,r=s.$ccache
if(r!=null)return r
return A.r2(a,s)},
r2(a,b){var s=a instanceof A.bi?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,r=A.qK(v.typeUniverse,s.name)
b.$ccache=r
return r},
ta(a){var s,r=v.types,q=r[a]
if(typeof q=="string"){s=A.ku(v.typeUniverse,q,!1)
r[a]=s
return s}return q},
t9(a){return A.bT(A.r(a))},
lT(a){var s
if(a instanceof A.aG)return A.t5(a.$r,a.bV())
s=a instanceof A.bi?A.nJ(a):null
if(s!=null)return s
if(t.dm.b(a))return J.ot(a).a
if(Array.isArray(a))return A.v(a)
return A.aO(a)},
bT(a){var s=a.r
return s==null?a.r=new A.et(a):s},
t5(a,b){var s,r,q=b,p=q.length
if(p===0)return t.bQ
if(0>=p)return A.a(q,0)
s=A.dd(v.typeUniverse,A.lT(q[0]),"@<0>")
for(r=1;r<p;++r){if(!(r<q.length))return A.a(q,r)
s=A.nj(v.typeUniverse,s,A.lT(q[r]))}return A.dd(v.typeUniverse,s,a)},
aV(a){return A.bT(A.ku(v.typeUniverse,a,!1))},
r1(a){var s=this
s.b=A.rx(s)
return s.b(a)},
rx(a){var s,r,q,p,o
if(a===t.K)return A.rc
if(A.bV(a))return A.rg
s=a.w
if(s===6)return A.r_
if(s===1)return A.nv
if(s===7)return A.r7
r=A.rw(a)
if(r!=null)return r
if(s===8){q=a.x
if(a.y.every(A.bV)){a.f="$i"+q
if(q==="q")return A.ra
if(a===t.m)return A.r9
return A.rf}}else if(s===10){p=A.t2(a.x,a.y)
o=p==null?A.nv:p
return o==null?A.b0(o):o}return A.qY},
rw(a){if(a.w===8){if(a===t.S)return A.ex
if(a===t.i||a===t.J)return A.rb
if(a===t.N)return A.re
if(a===t.y)return A.kC}return null},
r0(a){var s=this,r=A.qX
if(A.bV(s))r=A.qQ
else if(s===t.K)r=A.b0
else if(A.cn(s)){r=A.qZ
if(s===t.h6)r=A.qO
else if(s===t.dk)r=A.lO
else if(s===t.fQ)r=A.qM
else if(s===t.e6)r=A.G
else if(s===t.cD)r=A.qN
else if(s===t.an)r=A.qP}else if(s===t.S)r=A.al
else if(s===t.N)r=A.h
else if(s===t.y)r=A.ew
else if(s===t.J)r=A.dg
else if(s===t.i)r=A.aN
else if(s===t.m)r=A.lN
s.a=r
return s.a(a)},
qY(a){var s=this
if(a==null)return A.cn(s)
return A.ti(v.typeUniverse,A.tg(a,s),s)},
r_(a){if(a==null)return!0
return this.x.b(a)},
rf(a){var s,r=this
if(a==null)return A.cn(r)
s=r.f
if(a instanceof A.k)return!!a[s]
return!!J.bU(a)[s]},
ra(a){var s,r=this
if(a==null)return A.cn(r)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
s=r.f
if(a instanceof A.k)return!!a[s]
return!!J.bU(a)[s]},
r9(a){var s=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.k)return!!a[s.f]
return!0}if(typeof a=="function")return!0
return!1},
nu(a){if(typeof a=="object"){if(a instanceof A.k)return t.m.b(a)
return!0}if(typeof a=="function")return!0
return!1},
qX(a){var s=this
if(a==null){if(A.cn(s))return a}else if(s.b(a))return a
throw A.a8(A.nq(a,s),new Error())},
qZ(a){var s=this
if(a==null||s.b(a))return a
throw A.a8(A.nq(a,s),new Error())},
nq(a,b){return new A.d9("TypeError: "+A.n7(a,A.aI(b,null)))},
n7(a,b){return A.dD(a)+": type '"+A.aI(A.lT(a),null)+"' is not a subtype of type '"+b+"'"},
aM(a,b){return new A.d9("TypeError: "+A.n7(a,b))},
r7(a){var s=this
return s.x.b(a)||A.lD(v.typeUniverse,s).b(a)},
rc(a){return a!=null},
b0(a){if(a!=null)return a
throw A.a8(A.aM(a,"Object"),new Error())},
rg(a){return!0},
qQ(a){return a},
nv(a){return!1},
kC(a){return!0===a||!1===a},
ew(a){if(!0===a)return!0
if(!1===a)return!1
throw A.a8(A.aM(a,"bool"),new Error())},
qM(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.a8(A.aM(a,"bool?"),new Error())},
aN(a){if(typeof a=="number")return a
throw A.a8(A.aM(a,"double"),new Error())},
qN(a){if(typeof a=="number")return a
if(a==null)return a
throw A.a8(A.aM(a,"double?"),new Error())},
ex(a){return typeof a=="number"&&Math.floor(a)===a},
al(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.a8(A.aM(a,"int"),new Error())},
qO(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.a8(A.aM(a,"int?"),new Error())},
rb(a){return typeof a=="number"},
dg(a){if(typeof a=="number")return a
throw A.a8(A.aM(a,"num"),new Error())},
G(a){if(typeof a=="number")return a
if(a==null)return a
throw A.a8(A.aM(a,"num?"),new Error())},
re(a){return typeof a=="string"},
h(a){if(typeof a=="string")return a
throw A.a8(A.aM(a,"String"),new Error())},
lO(a){if(typeof a=="string")return a
if(a==null)return a
throw A.a8(A.aM(a,"String?"),new Error())},
lN(a){if(A.nu(a))return a
throw A.a8(A.aM(a,"JSObject"),new Error())},
qP(a){if(a==null)return a
if(A.nu(a))return a
throw A.a8(A.aM(a,"JSObject?"),new Error())},
nD(a,b){var s,r,q
for(s="",r="",q=0;q<a.length;++q,r=", ")s+=r+A.aI(a[q],b)
return s},
rm(a,b){var s,r,q,p,o,n,m=a.x,l=a.y
if(""===m)return"("+A.nD(l,b)+")"
s=l.length
r=m.split(",")
q=r.length-s
for(p="(",o="",n=0;n<s;++n,o=", "){p+=o
if(q===0)p+="{"
p+=A.aI(l[n],b)
if(q>=0)p+=" "+r[q];++q}return p+"})"},
nr(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=", ",a2=null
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
if(!(j===2||j===3||j===4||j===5||k===p))o+=" extends "+A.aI(k,a4)}o+=">"}else o=""
p=a3.x
i=a3.y
h=i.a
g=h.length
f=i.b
e=f.length
d=i.c
c=d.length
b=A.aI(p,a4)
for(a="",a0="",q=0;q<g;++q,a0=a1)a+=a0+A.aI(h[q],a4)
if(e>0){a+=a0+"["
for(a0="",q=0;q<e;++q,a0=a1)a+=a0+A.aI(f[q],a4)
a+="]"}if(c>0){a+=a0+"{"
for(a0="",q=0;q<c;q+=3,a0=a1){a+=a0
if(d[q+1])a+="required "
a+=A.aI(d[q+2],a4)+" "+d[q]}a+="}"}if(a2!=null){a4.toString
a4.length=a2}return o+"("+a+") => "+b},
aI(a,b){var s,r,q,p,o,n,m,l=a.w
if(l===5)return"erased"
if(l===2)return"dynamic"
if(l===3)return"void"
if(l===1)return"Never"
if(l===4)return"any"
if(l===6){s=a.x
r=A.aI(s,b)
q=s.w
return(q===11||q===12?"("+r+")":r)+"?"}if(l===7)return"FutureOr<"+A.aI(a.x,b)+">"
if(l===8){p=A.rB(a.x)
o=a.y
return o.length>0?p+("<"+A.nD(o,b)+">"):p}if(l===10)return A.rm(a,b)
if(l===11)return A.nr(a,b,null)
if(l===12)return A.nr(a.x,b,a.y)
if(l===13){n=a.x
m=b.length
n=m-1-n
if(!(n>=0&&n<m))return A.a(b,n)
return b[n]}return"?"},
rB(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
qL(a,b){var s=a.tR[b]
while(typeof s=="string")s=a.tR[s]
return s},
qK(a,b){var s,r,q,p,o,n=a.eT,m=n[b]
if(m==null)return A.ku(a,b,!1)
else if(typeof m=="number"){s=m
r=A.dc(a,5,"#")
q=A.kv(s)
for(p=0;p<s;++p)q[p]=r
o=A.db(a,b,q)
n[b]=o
return o}else return m},
qJ(a,b){return A.nl(a.tR,b)},
qI(a,b){return A.nl(a.eT,b)},
ku(a,b,c){var s,r=a.eC,q=r.get(b)
if(q!=null)return q
s=A.nc(A.na(a,null,b,!1))
r.set(b,s)
return s},
dd(a,b,c){var s,r,q=b.z
if(q==null)q=b.z=new Map()
s=q.get(c)
if(s!=null)return s
r=A.nc(A.na(a,b,c,!0))
q.set(c,r)
return r},
nj(a,b,c){var s,r,q,p=b.Q
if(p==null)p=b.Q=new Map()
s=c.as
r=p.get(s)
if(r!=null)return r
q=A.lL(a,b,c.w===9?c.y:[c])
p.set(s,q)
return q},
bo(a,b){b.a=A.r0
b.b=A.r1
return b},
dc(a,b,c){var s,r,q=a.eC.get(c)
if(q!=null)return q
s=new A.aR(null,null)
s.w=b
s.as=c
r=A.bo(a,s)
a.eC.set(c,r)
return r},
nh(a,b,c){var s,r=b.as+"?",q=a.eC.get(r)
if(q!=null)return q
s=A.qG(a,b,r,c)
a.eC.set(r,s)
return s},
qG(a,b,c,d){var s,r,q
if(d){s=b.w
r=!0
if(!A.bV(b))if(!(b===t.a||b===t.T))if(s!==6)r=s===7&&A.cn(b.x)
if(r)return b
else if(s===1)return t.a}q=new A.aR(null,null)
q.w=6
q.x=b
q.as=c
return A.bo(a,q)},
ng(a,b,c){var s,r=b.as+"/",q=a.eC.get(r)
if(q!=null)return q
s=A.qE(a,b,r,c)
a.eC.set(r,s)
return s},
qE(a,b,c,d){var s,r
if(d){s=b.w
if(A.bV(b)||b===t.K)return b
else if(s===1)return A.db(a,"ao",[b])
else if(b===t.a||b===t.T)return t.eH}r=new A.aR(null,null)
r.w=7
r.x=b
r.as=c
return A.bo(a,r)},
qH(a,b){var s,r,q=""+b+"^",p=a.eC.get(q)
if(p!=null)return p
s=new A.aR(null,null)
s.w=13
s.x=b
s.as=q
r=A.bo(a,s)
a.eC.set(q,r)
return r},
da(a){var s,r,q,p=a.length
for(s="",r="",q=0;q<p;++q,r=",")s+=r+a[q].as
return s},
qD(a){var s,r,q,p,o,n=a.length
for(s="",r="",q=0;q<n;q+=3,r=","){p=a[q]
o=a[q+1]?"!":":"
s+=r+p+o+a[q+2].as}return s},
db(a,b,c){var s,r,q,p=b
if(c.length>0)p+="<"+A.da(c)+">"
s=a.eC.get(p)
if(s!=null)return s
r=new A.aR(null,null)
r.w=8
r.x=b
r.y=c
if(c.length>0)r.c=c[0]
r.as=p
q=A.bo(a,r)
a.eC.set(p,q)
return q},
lL(a,b,c){var s,r,q,p,o,n
if(b.w===9){s=b.x
r=b.y.concat(c)}else{r=c
s=b}q=s.as+(";<"+A.da(r)+">")
p=a.eC.get(q)
if(p!=null)return p
o=new A.aR(null,null)
o.w=9
o.x=s
o.y=r
o.as=q
n=A.bo(a,o)
a.eC.set(q,n)
return n},
ni(a,b,c){var s,r,q="+"+(b+"("+A.da(c)+")"),p=a.eC.get(q)
if(p!=null)return p
s=new A.aR(null,null)
s.w=10
s.x=b
s.y=c
s.as=q
r=A.bo(a,s)
a.eC.set(q,r)
return r},
nf(a,b,c){var s,r,q,p,o,n=b.as,m=c.a,l=m.length,k=c.b,j=k.length,i=c.c,h=i.length,g="("+A.da(m)
if(j>0){s=l>0?",":""
g+=s+"["+A.da(k)+"]"}if(h>0){s=l>0?",":""
g+=s+"{"+A.qD(i)+"}"}r=n+(g+")")
q=a.eC.get(r)
if(q!=null)return q
p=new A.aR(null,null)
p.w=11
p.x=b
p.y=c
p.as=r
o=A.bo(a,p)
a.eC.set(r,o)
return o},
lM(a,b,c,d){var s,r=b.as+("<"+A.da(c)+">"),q=a.eC.get(r)
if(q!=null)return q
s=A.qF(a,b,c,r,d)
a.eC.set(r,s)
return s},
qF(a,b,c,d,e){var s,r,q,p,o,n,m,l
if(e){s=c.length
r=A.kv(s)
for(q=0,p=0;p<s;++p){o=c[p]
if(o.w===1){r[p]=o;++q}}if(q>0){n=A.bQ(a,b,r,0)
m=A.cj(a,c,r,0)
return A.lM(a,n,m,c!==m)}}l=new A.aR(null,null)
l.w=12
l.x=b
l.y=c
l.as=d
return A.bo(a,l)},
na(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
nc(a){var s,r,q,p,o,n,m,l=a.r,k=a.s
for(s=l.length,r=0;r<s;){q=l.charCodeAt(r)
if(q>=48&&q<=57)r=A.qw(r+1,q,l,k)
else if((((q|32)>>>0)-97&65535)<26||q===95||q===36||q===124)r=A.nb(a,r,l,k,!1)
else if(q===46)r=A.nb(a,r,l,k,!0)
else{++r
switch(q){case 44:break
case 58:k.push(!1)
break
case 33:k.push(!0)
break
case 59:k.push(A.bO(a.u,a.e,k.pop()))
break
case 94:k.push(A.qH(a.u,k.pop()))
break
case 35:k.push(A.dc(a.u,5,"#"))
break
case 64:k.push(A.dc(a.u,2,"@"))
break
case 126:k.push(A.dc(a.u,3,"~"))
break
case 60:k.push(a.p)
a.p=k.length
break
case 62:A.qy(a,k)
break
case 38:A.qx(a,k)
break
case 63:p=a.u
k.push(A.nh(p,A.bO(p,a.e,k.pop()),a.n))
break
case 47:p=a.u
k.push(A.ng(p,A.bO(p,a.e,k.pop()),a.n))
break
case 40:k.push(-3)
k.push(a.p)
a.p=k.length
break
case 41:A.qv(a,k)
break
case 91:k.push(a.p)
a.p=k.length
break
case 93:o=k.splice(a.p)
A.nd(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-1)
break
case 123:k.push(a.p)
a.p=k.length
break
case 125:o=k.splice(a.p)
A.qA(a.u,a.e,o)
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
return A.bO(a.u,a.e,m)},
qw(a,b,c,d){var s,r,q=b-48
for(s=c.length;a<s;++a){r=c.charCodeAt(a)
if(!(r>=48&&r<=57))break
q=q*10+(r-48)}d.push(q)
return a},
nb(a,b,c,d,e){var s,r,q,p,o,n,m=b+1
for(s=c.length;m<s;++m){r=c.charCodeAt(m)
if(r===46){if(e)break
e=!0}else{if(!((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124))q=r>=48&&r<=57
else q=!0
if(!q)break}}p=c.substring(b,m)
if(e){s=a.u
o=a.e
if(o.w===9)o=o.x
n=A.qL(s,o.x)[p]
if(n==null)A.b2('No "'+p+'" in "'+A.qc(o)+'"')
d.push(A.dd(s,o,n))}else d.push(p)
return m},
qy(a,b){var s,r=a.u,q=A.n9(a,b),p=b.pop()
if(typeof p=="string")b.push(A.db(r,p,q))
else{s=A.bO(r,a.e,p)
switch(s.w){case 11:b.push(A.lM(r,s,q,a.n))
break
default:b.push(A.lL(r,s,q))
break}}},
qv(a,b){var s,r,q,p=a.u,o=b.pop(),n=null,m=null
if(typeof o=="number")switch(o){case-1:n=b.pop()
break
case-2:m=b.pop()
break
default:b.push(o)
break}else b.push(o)
s=A.n9(a,b)
o=b.pop()
switch(o){case-3:o=b.pop()
if(n==null)n=p.sEA
if(m==null)m=p.sEA
r=A.bO(p,a.e,o)
q=new A.ej()
q.a=s
q.b=n
q.c=m
b.push(A.nf(p,r,q))
return
case-4:b.push(A.ni(p,b.pop(),s))
return
default:throw A.i(A.dt("Unexpected state under `()`: "+A.j(o)))}},
qx(a,b){var s=b.pop()
if(0===s){b.push(A.dc(a.u,1,"0&"))
return}if(1===s){b.push(A.dc(a.u,4,"1&"))
return}throw A.i(A.dt("Unexpected extended operation "+A.j(s)))},
n9(a,b){var s=b.splice(a.p)
A.nd(a.u,a.e,s)
a.p=b.pop()
return s},
bO(a,b,c){if(typeof c=="string")return A.db(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.qz(a,b,c)}else return c},
nd(a,b,c){var s,r=c.length
for(s=0;s<r;++s)c[s]=A.bO(a,b,c[s])},
qA(a,b,c){var s,r=c.length
for(s=2;s<r;s+=3)c[s]=A.bO(a,b,c[s])},
qz(a,b,c){var s,r,q=b.w
if(q===9){if(c===0)return b.x
s=b.y
r=s.length
if(c<=r)return s[c-1]
c-=r
b=b.x
q=b.w}else if(c===0)return b
if(q!==8)throw A.i(A.dt("Indexed base must be an interface type"))
s=b.y
if(c<=s.length)return s[c-1]
throw A.i(A.dt("Bad index "+c+" for "+b.t(0)))},
ti(a,b,c){var s,r=b.d
if(r==null)r=b.d=new Map()
s=r.get(c)
if(s==null){s=A.a6(a,b,null,c,null)
r.set(c,s)}return s},
a6(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b===d)return!0
if(A.bV(d))return!0
s=b.w
if(s===4)return!0
if(A.bV(b))return!1
if(b.w===1)return!0
r=s===13
if(r)if(A.a6(a,c[b.x],c,d,e))return!0
q=d.w
p=t.a
if(b===p||b===t.T){if(q===7)return A.a6(a,b,c,d.x,e)
return d===p||d===t.T||q===6}if(d===t.K){if(s===7)return A.a6(a,b.x,c,d,e)
return s!==6}if(s===7){if(!A.a6(a,b.x,c,d,e))return!1
return A.a6(a,A.lD(a,b),c,d,e)}if(s===6)return A.a6(a,p,c,d,e)&&A.a6(a,b.x,c,d,e)
if(q===7){if(A.a6(a,b,c,d.x,e))return!0
return A.a6(a,b,c,A.lD(a,d),e)}if(q===6)return A.a6(a,b,c,p,e)||A.a6(a,b,c,d.x,e)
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
if(!A.a6(a,j,c,i,e)||!A.a6(a,i,e,j,c))return!1}return A.nt(a,b.x,c,d.x,e)}if(q===11){if(b===t.g)return!0
if(p)return!1
return A.nt(a,b,c,d,e)}if(s===8){if(q!==8)return!1
return A.r8(a,b,c,d,e)}if(o&&q===10)return A.rd(a,b,c,d,e)
return!1},
nt(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
if(!A.a6(a3,a4.x,a5,a6.x,a7))return!1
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
if(!A.a6(a3,p[h],a7,g,a5))return!1}for(h=0;h<m;++h){g=l[h]
if(!A.a6(a3,p[o+h],a7,g,a5))return!1}for(h=0;h<i;++h){g=l[m+h]
if(!A.a6(a3,k[h],a7,g,a5))return!1}f=s.c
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
if(!A.a6(a3,e[a+2],a7,g,a5))return!1
break}}while(b<d){if(f[b+1])return!1
b+=3}return!0},
r8(a,b,c,d,e){var s,r,q,p,o,n=b.x,m=d.x
while(n!==m){s=a.tR[n]
if(s==null)return!1
if(typeof s=="string"){n=s
continue}r=s[m]
if(r==null)return!1
q=r.length
p=q>0?new Array(q):v.typeUniverse.sEA
for(o=0;o<q;++o)p[o]=A.dd(a,b,r[o])
return A.nm(a,p,null,c,d.y,e)}return A.nm(a,b.y,null,c,d.y,e)},
nm(a,b,c,d,e,f){var s,r=b.length
for(s=0;s<r;++s)if(!A.a6(a,b[s],d,e[s],f))return!1
return!0},
rd(a,b,c,d,e){var s,r=b.y,q=d.y,p=r.length
if(p!==q.length)return!1
if(b.x!==d.x)return!1
for(s=0;s<p;++s)if(!A.a6(a,r[s],c,q[s],e))return!1
return!0},
cn(a){var s=a.w,r=!0
if(!(a===t.a||a===t.T))if(!A.bV(a))if(s!==6)r=s===7&&A.cn(a.x)
return r},
bV(a){var s=a.w
return s===2||s===3||s===4||s===5||a===t.X},
nl(a,b){var s,r,q=Object.keys(b),p=q.length
for(s=0;s<p;++s){r=q[s]
a[r]=b[r]}},
kv(a){return a>0?new Array(a):v.typeUniverse.sEA},
aR:function aR(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
ej:function ej(){this.c=this.b=this.a=null},
et:function et(a){this.a=a},
ei:function ei(){},
d9:function d9(a){this.a=a},
qo(){var s,r,q
if(self.scheduleImmediate!=null)return A.rD()
if(self.MutationObserver!=null&&self.document!=null){s={}
r=self.document.createElement("div")
q=self.document.createElement("span")
s.a=null
new self.MutationObserver(A.bS(new A.k1(s),1)).observe(r,{childList:true})
return new A.k0(s,r,q)}else if(self.setImmediate!=null)return A.rE()
return A.rF()},
qp(a){self.scheduleImmediate(A.bS(new A.k2(t.M.a(a)),0))},
qq(a){self.setImmediate(A.bS(new A.k3(t.M.a(a)),0))},
qr(a){A.n4(B.M,t.M.a(a))},
n4(a,b){var s=B.d.a1(a.a,1000)
return A.qB(s<0?0:s,b)},
qB(a,b){var s=new A.d8()
s.cJ(a,b)
return s},
qC(a,b){var s=new A.d8()
s.cK(a,b)
return s},
ch(a){return new A.ed(new A.a5($.N,a.i("a5<0>")),a.i("ed<0>"))},
cg(a,b){a.$2(0,null)
b.b=!0
return b.a},
bp(a,b){A.qR(a,b)},
cf(a,b){b.bp(a)},
ce(a,b){b.bq(A.b3(a),A.br(a))},
qR(a,b){var s,r,q=new A.ky(b),p=new A.kz(b)
if(a instanceof A.a5)a.cb(q,p,t.z)
else{s=t.z
if(a instanceof A.a5)a.b7(q,p,s)
else{r=new A.a5($.N,t._)
r.a=8
r.c=a
r.cb(q,p,s)}}},
ck(a){var s=function(b,c){return function(d,e){while(true){try{b(d,e)
break}catch(r){e=r
d=c}}}}(a,1)
return $.N.bA(new A.kK(s),t.H,t.S,t.z)},
ne(a,b,c){return 0},
l9(a){var s
if(t.C.b(a)){s=a.gaI()
if(s!=null)return s}return B.l},
r3(a,b){var s,r,q,p=$.N
if(p===B.e)return null
s=p.co(a,b)
if(s==null)return null
r=s.a
q=s.b
if(t.C.b(r))A.lr(r,q)
return s},
r4(a,b){var s
if($.N!==B.e){s=A.r3(a,b)
if(s!=null)return s}if(b==null)if(t.C.b(a)){b=a.gaI()
if(b==null){A.lr(a,B.l)
b=B.l}}else b=B.l
else if(t.C.b(a))A.lr(a,b)
return new A.am(a,b)},
lH(a,b,c){var s,r,q,p,o={},n=o.a=a
for(s=t._;r=n.a,(r&4)!==0;n=a){a=s.a(n.c)
o.a=a}if(n===b){s=A.qd()
b.bc(new A.am(new A.aX(!0,n,null,"Cannot complete a future with itself"),s))
return}q=b.a&1
s=n.a=r|q
if((s&24)===0){p=t.F.a(b.c)
b.a=b.a&1|4
b.c=n
n.c_(p)
return}if(!c)if(b.c==null)n=(s&16)===0||q!==0
else n=!1
else n=!0
if(n){p=b.aV()
b.aT(o.a)
A.ca(b,p)
return}b.a^=2
b.b.aq(new A.kb(o,b))},
ca(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=d.a=a
for(s=t.t,r=t.F;;){q={}
p=c.a
o=(p&16)===0
n=!o
if(b==null){if(n&&(p&1)===0){m=s.a(c.c)
c.b.bu(m.a,m.b)}return}q.a=b
l=b.a
for(c=b;l!=null;c=l,l=k){c.a=null
A.ca(d.a,c)
q.a=l
k=l.a}p=d.a
j=p.c
q.b=n
q.c=j
if(o){i=c.c
i=(i&1)!==0||(i&15)===8}else i=!0
if(i){h=c.b.b
if(n){c=p.b
c=!(c===h||c.gao()===h.gao())}else c=!1
if(c){c=d.a
m=s.a(c.c)
c.b.bu(m.a,m.b)
return}g=$.N
if(g!==h)$.N=h
else g=null
c=q.a.c
if((c&15)===8)new A.kf(q,d,n).$0()
else if(o){if((c&1)!==0)new A.ke(q,j).$0()}else if((c&2)!==0)new A.kd(d,q).$0()
if(g!=null)$.N=g
c=q.c
if(c instanceof A.a5){p=q.a.$ti
p=p.i("ao<2>").b(c)||!p.y[1].b(c)}else p=!1
if(p){f=q.a.b
if((c.a&24)!==0){e=r.a(f.c)
f.c=null
b=f.aW(e)
f.a=c.a&30|f.a&1
f.c=c.c
d.a=c
continue}else A.lH(c,f,!0)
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
rn(a,b){if(t.B.b(a))return b.bA(a,t.z,t.K,t.l)
if(t.A.b(a))return b.b5(a,t.z,t.K)
throw A.i(A.l8(a,"onError",u.c))},
rk(){var s,r
for(s=$.ci;s!=null;s=$.ci){$.dj=null
r=s.b
$.ci=r
if(r==null)$.di=null
s.a.$0()}},
ry(){$.lR=!0
try{A.rk()}finally{$.dj=null
$.lR=!1
if($.ci!=null)$.m3().$1(A.nI())}},
nF(a){var s=new A.ee(a),r=$.di
if(r==null){$.ci=$.di=s
if(!$.lR)$.m3().$1(A.nI())}else $.di=r.b=s},
ru(a){var s,r,q,p=$.ci
if(p==null){A.nF(a)
$.dj=$.di
return}s=new A.ee(a)
r=$.dj
if(r==null){s.b=p
$.ci=$.dj=s}else{q=r.b
s.b=q
$.dj=r.b=s
if(q==null)$.di=s}},
u6(a,b){A.bR(a,"stream",t.K)
return new A.ep(b.i("ep<0>"))},
tB(a,b,c){return A.rt(a,b,null,c)},
rt(a,b,c,d){return $.N.cr(c,b).aF(a,d)},
rr(a,b,c,d,e){A.kE(A.b0(d),t.l.a(e))},
kE(a,b){A.ru(new A.kF(a,b))},
kG(a,b,c,d,e){var s,r
t.D.a(a)
t.I.a(b)
t.v.a(c)
e.i("0()").a(d)
r=$.N
if(r===c)return d.$0()
$.N=c
s=r
try{r=d.$0()
return r}finally{$.N=s}},
lS(a,b,c,d,e,f,g){var s,r
t.D.a(a)
t.I.a(b)
t.v.a(c)
f.i("@<0>").A(g).i("1(2)").a(d)
g.a(e)
r=$.N
if(r===c)return d.$1(e)
$.N=c
s=r
try{r=d.$1(e)
return r}finally{$.N=s}},
nB(a,b,c,d,e,f,g,h,i){var s,r
t.D.a(a)
t.I.a(b)
t.v.a(c)
g.i("@<0>").A(h).A(i).i("1(2,3)").a(d)
h.a(e)
i.a(f)
r=$.N
if(r===c)return d.$2(e,f)
$.N=c
s=r
try{r=d.$2(e,f)
return r}finally{$.N=s}},
nz(a,b,c,d,e){return e.i("0()").a(d)},
nA(a,b,c,d,e,f){return e.i("@<0>").A(f).i("1(2)").a(d)},
ny(a,b,c,d,e,f,g){return e.i("@<0>").A(f).A(g).i("1(2,3)").a(d)},
rq(a,b,c,d,e){A.b0(d)
t.gO.a(e)
return null},
nC(a,b,c,d){var s,r
t.M.a(d)
if(B.e!==c){s=B.e.gao()
r=c.gao()
d=s!==r?c.ce(d):c.bo(d,t.H)}A.nF(d)},
rp(a,b,c,d,e){t.w.a(d)
t.M.a(e)
return A.n4(d,B.e!==c?c.bo(e,t.H):e)},
ro(a,b,c,d,e){var s
t.w.a(d)
t.cB.a(e)
if(B.e!==c)e=c.cf(e,t.H,t.aF)
s=B.d.a1(d.a,1000)
return A.qC(s<0?0:s,e)},
rs(a,b,c,d){A.tr(A.j(A.h(d)))},
nx(a,b,c,d,e){var s,r,q
t.fr.a(d)
t.aK.a(e)
if(d==null)d=B.bd
if(e==null)s=c.gbW()
else{r=t.X
s=A.p7(e,r,r)}r=new A.eh(c.gc5(),c.gc7(),c.gc6(),c.gc2(),c.gc3(),c.gc1(),c.gbS(),c.gc8(),c.gbQ(),c.gbP(),c.gc0(),c.gbT(),c.gbi(),c,s)
q=d.a
if(q!=null)r.as=new A.Q(r,q,t.ek)
return r},
k1:function k1(a){this.a=a},
k0:function k0(a,b,c){this.a=a
this.b=b
this.c=c},
k2:function k2(a){this.a=a},
k3:function k3(a){this.a=a},
d8:function d8(){this.c=0},
kt:function kt(a,b){this.a=a
this.b=b},
ks:function ks(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
ed:function ed(a,b){this.a=a
this.b=!1
this.$ti=b},
ky:function ky(a){this.a=a},
kz:function kz(a){this.a=a},
kK:function kK(a){this.a=a},
aH:function aH(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
bn:function bn(a,b){this.a=a
this.$ti=b},
am:function am(a,b){this.a=a
this.b=b},
eg:function eg(){},
cW:function cW(a,b){this.a=a
this.$ti=b},
bd:function bd(a,b,c,d,e){var _=this
_.a=null
_.b=a
_.c=b
_.d=c
_.e=d
_.$ti=e},
a5:function a5(a,b){var _=this
_.a=0
_.b=a
_.c=null
_.$ti=b},
k8:function k8(a,b){this.a=a
this.b=b},
kc:function kc(a,b){this.a=a
this.b=b},
kb:function kb(a,b){this.a=a
this.b=b},
ka:function ka(a,b){this.a=a
this.b=b},
k9:function k9(a,b){this.a=a
this.b=b},
kf:function kf(a,b,c){this.a=a
this.b=b
this.c=c},
kg:function kg(a,b){this.a=a
this.b=b},
kh:function kh(a){this.a=a},
ke:function ke(a,b){this.a=a
this.b=b},
kd:function kd(a,b){this.a=a
this.b=b},
ee:function ee(a){this.a=a
this.b=null},
ep:function ep(a){this.$ti=a},
Q:function Q(a,b,c){this.a=a
this.b=b
this.$ti=c},
cc:function cc(){},
eh:function eh(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o){var _=this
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
k5:function k5(a,b,c){this.a=a
this.b=b
this.c=c},
k6:function k6(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
k4:function k4(a,b){this.a=a
this.b=b},
eo:function eo(){},
kq:function kq(a,b,c){this.a=a
this.b=b
this.c=c},
kr:function kr(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
kp:function kp(a,b){this.a=a
this.b=b},
cd:function cd(a){this.a=a},
kF:function kF(a,b){this.a=a
this.b=b},
ev:function ev(a,b,c,d,e,f,g,h,i,j,k,l,m){var _=this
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
my(a,b){return new A.cX(a.i("@<0>").A(b).i("cX<1,2>"))},
n8(a,b){var s=a[b]
return s===a?null:s},
lJ(a,b,c){if(c==null)a[b]=a
else a[b]=c},
lI(){var s=Object.create(null)
A.lJ(s,"<non-identifier-key>",s)
delete s["<non-identifier-key>"]
return s},
pi(a,b){return new A.aP(a.i("@<0>").A(b).i("aP<1,2>"))},
ap(a,b,c){return b.i("@<0>").A(c).i("ll<1,2>").a(A.t6(a,new A.aP(b.i("@<0>").A(c).i("aP<1,2>"))))},
S(a,b){return new A.aP(a.i("@<0>").A(b).i("aP<1,2>"))},
lm(a){return new A.be(a.i("be<0>"))},
H(a){return new A.be(a.i("be<0>"))},
ln(a,b){return b.i("mE<0>").a(A.t7(a,new A.be(b.i("be<0>"))))},
lK(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
bf(a,b,c){var s=new A.aF(a,b,c.i("aF<0>"))
s.c=a.e
return s},
p7(a,b,c){var s=A.my(b,c)
a.a3(0,new A.ft(s,b,c))
return s},
lh(a,b){var s=J.F(a.a)
if(new A.bK(s,a.b,a.$ti.i("bK<1>")).l())return s.gn()
return null},
a_(a,b,c){var s=A.pi(b,c)
a.a3(0,new A.fB(s,b,c))
return s},
cA(a,b){var s,r,q=A.lm(b)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.y)(a),++r)q.m(0,b.a(a[r]))
return q},
bB(a,b){var s=A.lm(b)
s.B(0,a)
return s},
lo(a){var s,r
if(A.lY(a))return"{...}"
s=new A.bH("")
try{r={}
B.b.m($.aJ,a)
s.a+="{"
r.a=!0
a.a3(0,new A.fD(r,s))
s.a+="}"}finally{if(0>=$.aJ.length)return A.a($.aJ,-1)
$.aJ.pop()}r=s.a
return r.charCodeAt(0)==0?r:r},
nk(){throw A.i(A.aL("Cannot change an unmodifiable set"))},
cX:function cX(a){var _=this
_.a=0
_.e=_.d=_.c=_.b=null
_.$ti=a},
cY:function cY(a,b){this.a=a
this.$ti=b},
cZ:function cZ(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
be:function be(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
em:function em(a){this.a=a
this.c=this.b=null},
aF:function aF(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
ft:function ft(a,b,c){this.a=a
this.b=b
this.c=c},
fB:function fB(a,b,c){this.a=a
this.b=b
this.c=c},
A:function A(){},
K:function K(){},
fC:function fC(a){this.a=a},
fD:function fD(a,b){this.a=a
this.b=b},
c8:function c8(){},
de:function de(){},
b_:function b_(){},
d6:function d6(){},
eu:function eu(){},
cT:function cT(a,b){this.a=a
this.$ti=b},
df:function df(){},
rl(a,b){var s,r,q,p=null
try{p=JSON.parse(a)}catch(r){s=A.b3(r)
q=A.fp(String(s),null)
throw A.i(q)}q=A.kB(p)
return q},
kB(a){var s
if(a==null)return null
if(typeof a!="object")return a
if(!Array.isArray(a))return new A.ek(a,Object.create(null))
for(s=0;s<a.length;++s)a[s]=A.kB(a[s])
return a},
mC(a,b,c){return new A.cy(a,b)},
qV(a){return a.aH()},
qt(a,b){return new A.kk(a,[],A.t1())},
qu(a,b,c){var s,r=new A.bH(""),q=A.qt(r,b)
q.b8(a)
s=r.a
return s.charCodeAt(0)==0?s:s},
ek:function ek(a,b){this.a=a
this.b=b
this.c=null},
el:function el(a){this.a=a},
dy:function dy(){},
dA:function dA(){},
cy:function cy(a,b){this.a=a
this.b=b},
dL:function dL(a,b){this.a=a
this.b=b},
fx:function fx(){},
fz:function fz(a){this.b=a},
fy:function fy(a){this.a=a},
kl:function kl(){},
km:function km(a,b){this.a=a
this.b=b},
kk:function kk(a,b,c){this.c=a
this.a=b
this.b=c},
bs(a){var s=A.fH(a,null)
if(s!=null)return s
throw A.i(A.fp(a,null))},
t4(a){var s=A.lq(a)
if(s!=null)return s
throw A.i(A.fp("Invalid double",a))},
p2(a,b){a=A.a8(a,new Error())
if(a==null)a=A.b0(a)
a.stack=b.t(0)
throw a},
aB(a,b,c,d){var s,r=J.pd(a,d)
if(a!==0&&b!=null)for(s=0;s<a;++s)r[s]=b
return r},
bC(a,b,c){var s,r=A.f([],c.i("E<0>"))
for(s=J.F(a);s.l();)B.b.m(r,c.a(s.gn()))
if(b)return r
r.$flags=1
return r},
n(a,b){var s,r
if(Array.isArray(a))return A.f(a.slice(0),b.i("E<0>"))
s=A.f([],b.i("E<0>"))
for(r=J.F(a);r.l();)B.b.m(s,r.gn())
return s},
mF(a,b){var s=A.bC(a,!1,b)
s.$flags=3
return s},
qj(a){var s
A.cN(0,"start")
s=A.n(a,t.S)
return A.pr(s)},
e(a,b,c){return new A.bA(a,A.mB(a,!1,b,c,!1,""))},
n3(a,b,c){var s=J.F(b)
if(!s.l())return a
if(c.length===0){do a+=A.j(s.gn())
while(s.l())}else{a+=A.j(s.gn())
while(s.l())a=a+c+A.j(s.gn())}return a},
qd(){return A.br(new Error())},
mv(a){if(a<-864e13||a>864e13)A.b2(A.aj(a,-864e13,864e13,"millisecondsSinceEpoch",null))
A.bR(!1,"isUtc",t.y)
return new A.ae(a,0,!1)},
ab(a,b,c){var s=A.mK(a,b,c,0,0,0,0,0,!1)
return new A.ae(s==null?new A.dB(a,b,c,0,0,0,0,0).$0():s,0,!1)},
p_(a,b,c){var s=A.mK(a,b,c,0,0,0,0,0,!0)
return new A.ae(s==null?new A.dB(a,b,c,0,0,0,0,0).$0():s,0,!0)},
p1(a,b,c){var s="microsecond"
if(b<0||b>999)throw A.i(A.aj(b,0,999,s,null))
if(a<-864e13||a>864e13)throw A.i(A.aj(a,-864e13,864e13,"millisecondsSinceEpoch",null))
if(a===864e13&&b!==0)throw A.i(A.l8(b,s,"Time including microseconds is outside valid range"))
A.bR(c,"isUtc",t.y)
return a},
p0(a){var s=Math.abs(a),r=a<0?"-":""
if(s>=1000)return""+a
if(s>=100)return r+"0"+s
if(s>=10)return r+"00"+s
return r+"000"+s},
mw(a){if(a>=100)return""+a
if(a>=10)return"0"+a
return"00"+a},
dC(a){if(a>=10)return""+a
return"0"+a},
mx(a,b,c){return new A.av(b+1000*c+36e8*a)},
dD(a){if(typeof a=="number"||A.kC(a)||a==null)return J.o(a)
if(typeof a=="string")return JSON.stringify(a)
return A.mJ(a)},
p3(a,b){A.bR(a,"error",t.K)
A.bR(b,"stackTrace",t.l)
A.p2(a,b)},
dt(a){return new A.ds(a)},
bZ(a,b){return new A.aX(!1,null,b,a)},
l8(a,b,c){return new A.aX(!0,a,b,c)},
lC(a,b){return new A.cM(null,null,!0,a,b,"Value not in range")},
aj(a,b,c,d,e){return new A.cM(b,c,!0,a,d,"Invalid value")},
q0(a,b,c,d){if(a<b||a>c)throw A.i(A.aj(a,b,c,d,null))
return a},
jb(a,b,c){if(0>a||a>c)throw A.i(A.aj(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.i(A.aj(b,a,c,"end",null))
return b}return c},
cN(a,b){if(a<0)throw A.i(A.aj(a,0,null,b,null))
return a},
fu(a,b,c,d,e){return new A.dE(b,!0,a,e,"Index out of range")},
aL(a){return new A.cU(a)},
n6(a){return new A.e9(a)},
jT(a){return new A.c6(a)},
aa(a){return new A.dz(a)},
fp(a,b){return new A.fo(a,b)},
pc(a,b,c){var s,r
if(A.lY(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}s=A.f([],t.s)
B.b.m($.aJ,a)
try{A.rh(a,s)}finally{if(0>=$.aJ.length)return A.a($.aJ,-1)
$.aJ.pop()}r=A.n3(b,t.hf.a(s),", ")+c
return r.charCodeAt(0)==0?r:r},
li(a,b,c){var s,r
if(A.lY(a))return b+"..."+c
s=new A.bH(b)
B.b.m($.aJ,a)
try{r=s
r.a=A.n3(r.a,a,", ")}finally{if(0>=$.aJ.length)return A.a($.aJ,-1)
$.aJ.pop()}s.a+=c
r=s.a
return r.charCodeAt(0)==0?r:r},
rh(a,b){var s,r,q,p,o,n,m,l=a.gu(a),k=0,j=0
for(;;){if(!(k<80||j<3))break
if(!l.l())return
s=A.j(l.gn())
B.b.m(b,s)
k+=s.length+2;++j}if(!l.l()){if(j<=5)return
if(0>=b.length)return A.a(b,-1)
r=b.pop()
if(0>=b.length)return A.a(b,-1)
q=b.pop()}else{p=l.gn();++j
if(!l.l()){if(j<=4){B.b.m(b,A.j(p))
return}r=A.j(p)
if(0>=b.length)return A.a(b,-1)
q=b.pop()
k+=r.length+2}else{o=l.gn();++j
for(;l.l();p=o,o=n){n=l.gn();++j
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
mG(a,b,c,d){var s
if(B.i===c){s=B.d.gM(a)
b=J.aW(b)
return A.lG(A.bl(A.bl($.l6(),s),b))}if(B.i===d){s=B.d.gM(a)
b=J.aW(b)
c=J.aW(c)
return A.lG(A.bl(A.bl(A.bl($.l6(),s),b),c))}s=B.d.gM(a)
b=J.aW(b)
c=J.aW(c)
d=J.aW(d)
d=A.lG(A.bl(A.bl(A.bl(A.bl($.l6(),s),b),c),d))
return d},
dB:function dB(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
ae:function ae(a,b,c){this.a=a
this.b=b
this.c=c},
av:function av(a){this.a=a},
R:function R(){},
ds:function ds(a){this.a=a},
bb:function bb(){},
aX:function aX(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
cM:function cM(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
dE:function dE(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
cU:function cU(a){this.a=a},
e9:function e9(a){this.a=a},
c6:function c6(a){this.a=a},
dz:function dz(a){this.a=a},
dV:function dV(){},
cR:function cR(){},
k7:function k7(a){this.a=a},
fo:function fo(a,b){this.a=a
this.b=b},
d:function d(){},
U:function U(a,b,c){this.a=a
this.b=b
this.$ti=c},
ag:function ag(){},
k:function k(){},
es:function es(){},
e6:function e6(){this.b=this.a=0},
e3:function e3(a){var _=this
_.a=a
_.c=_.b=0
_.d=-1},
bH:function bH(a){this.a=a},
p6(a,b){var s,r=v.G.Promise,q=new A.fs(a)
if(typeof q=="function")A.b2(A.bZ("Attempting to rewrap a JS function.",null))
s=function(c,d){return function(e,f){return c(d,e,f,arguments.length)}}(A.qT,q)
s[$.l4()]=q
return A.lN(new r(s))},
fE:function fE(a){this.a=a},
fs:function fs(a){this.a=a},
fq:function fq(a){this.a=a},
fr:function fr(a){this.a=a},
lP(a){var s
if(typeof a=="function")throw A.i(A.bZ("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d){return b(c,d,arguments.length)}}(A.qS,a)
s[$.l4()]=a
return s},
qS(a,b,c){t.Z.a(a)
if(A.al(c)>=1)return a.$1(b)
return a.$0()},
qT(a,b,c,d){t.Z.a(a)
A.al(d)
if(d>=2)return a.$2(b,c)
if(d===1)return a.$1(b)
return a.$0()},
rW(a,b,c){var s,r
if(b==null)return c.a(new a())
if(b instanceof Array)switch(b.length){case 0:return c.a(new a())
case 1:return c.a(new a(b[0]))
case 2:return c.a(new a(b[0],b[1]))
case 3:return c.a(new a(b[0],b[1],b[2]))
case 4:return c.a(new a(b[0],b[1],b[2],b[3]))}s=[null]
B.b.B(s,b)
r=a.bind.apply(a,s)
String(r)
return c.a(new r())},
tu(a,b){var s=new A.a5($.N,b.i("a5<0>")),r=new A.cW(s,b.i("cW<0>"))
a.then(A.bS(new A.l_(r,b),1),A.bS(new A.l0(r),1))
return s},
l_:function l_(a,b){this.a=a
this.b=b},
l0:function l0(a){this.a=a},
tz(a,b){var s,r,q,p,o,n,m,l,k=A.H(t.N),j=B.a.k(a).toLowerCase()
for(s=$.on(),s=new A.a3(s,A.r(s).i("a3<1,2>")).gu(0);s.l();){r=s.d
q=r.a
if(!A.O(j,q,0))q=A.O(q,j,0)
else q=!0
if(q){k.B(0,r.b)
break}}for(s=b.length,q=t.s,p=0;p<b.length;b.length===s||(0,A.y)(b),++p){o=B.a.k(b[p])
if(o.length===0)continue
n=B.a.a5(o,A.e("\\s+",!0,!1))
m=n.length
if(m!==0){if(0>=m)return A.a(n,0)
l=B.a.k(n[0])
if(!B.b.h(A.f(["\u0639\u0631\u0636","\u0643\u064a\u0633","\u0639\u0644\u0628\u0629","\u0628\u0627\u0643\u064a\u062a","\u0643\u0631\u062a\u0648\u0646\u0629","\u0632\u062c\u0627\u062c\u0629","\u0628\u0631\u0637\u0645\u0627\u0646","\u0639\u0628\u0648\u0629","\u0642\u0637\u0639\u0629","\u0645\u0646\u062a\u062c","\u0645\u0646\u062a\u062c\u0627\u062a"],q),l))if(l.length>=3&&!k.v(0,new A.l1(l)))k.m(0,l)}}s=A.n(k,k.$ti.c)
return s},
l1:function l1(a){this.a=a},
dZ(a){return J.dq(a,new A.fO())},
pv(a){var s,r,q,p,o,n=A.f([],t.gE)
for(s=J.F(a),r=t.N;s.l();){q=s.gn()
p=B.a.k(q.gbn())
o=q.gaL()
o=o==null?null:B.a.k(o)
n.push(A.ap(["barcode",p,"name",o==null?"":o],r,r))}return n},
pw(a){var s,r,q,p,o,n=new A.fP(),m=t.N,l=A.S(m,t.gI)
t.fF.a(a)
s=a==null?B.an:a
m=A.a_(s,m,t.z)
m=new A.a3(m,A.r(m).i("a3<1,2>")).gu(0)
s=t.f
while(m.l()){r=m.d
q=r.a
p=s.a(r.b)
o=p.j(0,"productSetVersion")
o=o==null?null:J.o(o)
if(o==null)o=""
l.q(0,q+"|"+o,new A.bD(n.$1(p.j(0,"selectedBarcodes")),n.$1(p.j(0,"selectedProductNames"))))}return l},
c5(a1,a2){var s=0,r=A.ch(t.L),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0
var $async$c5=A.ck(function(a3,a4){if(a3===1){o.push(a4)
s=p}for(;;)switch(s){case 0:if(!A.dZ(a1)){q=a1
s=1
break}n=A.pv(a2)
k=n
j=A.v(k)
i=new A.C(k,j.i("b(1)").a(new A.fN()),j.i("C<1,b>")).H(0,"\x02")
j=t.N
k=A.H(j)
for(h=J.a7(a1),g=h.gu(a1);g.l();){f=g.gn().dy
if(f!=null)k.m(0,f.y)}if(k.h(0,""))throw A.i(B.o)
e=A.S(j,t.gI)
k=A.bf(k,k.r,k.$ti.c),g=k.$ti.c
case 3:if(!k.l()){s=4
break}f=k.d
m=f==null?g.a(f):f
f=A.H(j)
for(d=h.gu(a1);d.l();){c=d.gn().dy
if(c!=null&&c.y===m)f.m(0,c.a)}b=A.j(m)+"\x03"+f.H(0,",")+"\x03"+i
l=$.fM.j(0,b)
s=l==null?5:6
break
case 5:p=8
s=11
return A.bp($.mL.$2(m,n),$async$c5)
case 11:l=a4
p=2
s=10
break
case 8:p=7
a0=o.pop()
throw A.i(B.o)
s=10
break
case 7:s=2
break
case 10:if($.fM.a>20)$.fM.aw(0)
$.fM.q(0,b,l)
case 6:e.B(0,l)
s=3
break
case 4:q=A.pu(a1,e)
s=1
break
case 1:return A.cf(q,r)
case 2:return A.ce(o.at(-1),r)}})
return A.cg($async$c5,r)},
pu(b0,b1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=null,a9=A.f([],t.n)
for(s=J.F(b0),r=t.bk;s.l();){q=s.gn()
p=q.dy
if(p==null)a9.push(q)
else{o=q.a
n=o+"|"+p.a
m=b1.j(0,n)
m=m==null?a8:m.a
if(m==null)m=B.h
n=b1.j(0,n)
n=n==null?a8:n.b
if(n==null)n=B.h
r.a(m)
r.a(B.h)
r.a(n)
l=q.b
k=q.c
j=q.d
i=q.e
h=q.f
g=q.r
f=q.w
e=q.x
d=q.y
c=q.at
b=q.ax
a=q.ay
a0=q.ch
a1=q.CW
a2=q.cx
a3=q.cy
a4=q.db
a5=q.dx
a6=q.fr
a7=q.fx
q=q.fy
a9.push(new A.V(o,l,k,j,i,h,g,f,e,d,B.h,m,n,c,b,a,a0,a1,a2,a3,a4,a5,p,a6,a7,q))}}return a9},
bD:function bD(a,b){this.a=a
this.b=b},
e_:function e_(){},
fO:function fO(){},
fP:function fP(){},
fQ:function fQ(){},
fN:function fN(){},
hf(a){var s,r,q,p,o,n,m,l,k=A.H(t.N)
for(s=J.F(a);s.l();){r=s.gn()
for(q=r.y,p=q.length,o=0;o<q.length;q.length===p||(0,A.y)(q),++o){n=B.a.k(q[o])
if(n.length!==0)k.m(0,n)}q=B.a.k(r.c)
if(q.length!==0)k.m(0,q)
q=B.a.k(r.b)
if(q.length!==0)k.m(0,q)
q=r.dy
m=q!=null?q.r:r.as
for(r=m.length,o=0;o<m.length;m.length===r||(0,A.y)(m),++o){l=B.a.k(m[o]).split(" ")
if(l.length!==0&&B.b.gE(l).length>=3)k.m(0,B.b.gE(l))}}return k},
pU(a7,a8,a9,b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=J.Y(b1)
if(a6.gK(b1))return null
s=b2!=null
r=s&&b2.ch.length!==0?b2.ch:a9
q=s&&b2.cx.length!==0?b2.cx:b0
p=s&&b2.cy.length!==0?b2.cy:a8
o=s&&J.at(b2.f)?b2.f:a7
n=B.a.k(r)
if(n.length!==0){m=A.lh(a6.X(b1,new A.iP(n.toLowerCase())),t.p)
if(m!=null)return m}if(B.a.k(q).length!==0){m=A.lh(a6.X(b1,new A.iQ(A.z(q))),t.p)
if(m!=null)return m}if(B.a.k(p).length!==0){m=A.lh(a6.X(b1,new A.iR(A.z(p))),t.p)
if(m!=null)return m}n=J.Y(o)
if(n.gS(o)){l=A.S(t.p,t.S)
k=A.hf(b1)
for(j=a6.gu(b1),i=t.N;j.l();){h=j.gn()
g=h.e
f=!0
if(g!=="by_spend")if(g!=="combo_spend")f=g!=="by_quantity"&&h.f>0
if(f){if(g!=="combo_spend")g=h.x==="AND"&&h.y.length>1
else g=!0
if(g&&h.y.length!==0){e=A.H(i)
for(g=n.gu(o),f=h.y;g.l();){d=A.z(g.gn().a)
for(c=f.length,b=0;b<f.length;f.length===c||(0,A.y)(f),++b){a=f[b]
a0=A.z(a)
if(A.O(d,a0,0))e.m(0,a)}}if(!B.b.ai(f,new A.iS(e)))continue}for(g=n.gu(o),f=h.c,a1=0,a2=0;g.l();){c=g.gn()
if(A.aE(c,f,h,k,b1,!0)){a1+=c.gaX();++a2}}if(a2>0){g=h.f
g=g>0&&a1>=g}else g=!1
if(g)l.q(0,h,B.c.C(h.f)*100+a2)}else{for(g=n.gu(o),f=h.c,a3=0,a2=0;g.l();){c=g.gn()
if(A.aE(c,f,h,k,b1,!0)){a3+=A.cK(c);++a2}}if(a2>0&&a3>=h.d)l.q(0,h,h.d*100+a2)}}if(l.a!==0){a6=l.$ti.i("a3<1,2>")
a4=A.n(new A.a3(l,a6),a6.i("d.E"))
B.b.a4(a4,new A.iT())
return B.b.gE(a4).a}}if(s&&b2.c>0){a6=a6.X(b1,new A.iU(b2))
a5=A.n(a6,a6.$ti.i("d.E"))
B.b.a4(a5,new A.iV())
if(a5.length!==0)return B.b.gE(a5)}return null},
pW(a,b,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=A.pU(B.m,"","","",b,a0)
if(c==null)return null
s=a0==null
r=!s
q=r&&J.at(a0.f)?a0.f:B.m
p=A.hf(b)
o=J.Y(q)
n=0
if(o.gS(q))for(r=o.gu(q),o=c.c,m=0;r.l();){l=r.gn()
if(A.aE(l,o,c,p,b,!0)){n+=A.cK(l)
m+=l.gaX()}}else m=r&&a0.c>0&&c.gO()?a0.c:0
d.a=1
if(c.gO()){k=c.gU()>0?c.gU():c.f
if(k>0&&m>=k)if(a){j=c.f
j=j>0?j:k
i=j>0?B.c.ar(m,j):1
d.a=i
if(i<1)d.a=1}else d.a=1}else{r=c.d
if(r>0&&n>=r)if(a){i=B.d.ar(n,r)
d.a=i
if(i<1)d.a=1}}if(c.gW()>0)h=c.gW()
else{r=c.ay
if(r>0)h=r
else{s=s?null:a0.db
if(s==null)s=0
h=s}}g=h*d.a
s=c.cy
r=A.v(s)
o=r.i("C<1,T>")
A.n(new A.C(s,r.i("T(1)").a(new A.iO(d)),o),o.i("x.E"))
s=d.a
if(s>1)if(c.at==="voucher"||h>0){f=g===B.c.aE(g)?B.c.C(g):g
s=d.a
e=""+s+" \xd7 "+c.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f)+" \u062c\u0646\u064a\u0647)"}else e=""+s+" \xd7 "+c.ax
else e=c.ax
return new A.I(c,s,n>0?n:c.d,g,e,B.h,0)},
pH(b5,b6,b7,b8,b9,c0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=J.bX(b7,new A.hy()),b4=A.n(b3,b3.$ti.i("d.E"))
B.b.a4(b4,new A.hz())
b3=t.S
s=A.H(b3)
r=A.f([],t.s)
q=t.i
p=A.S(b3,q)
for(b3=J.Y(b8),o=0;o<b3.gp(b8);++o){n=c0.j(0,o)
if(n==null)n=0
if(n<=0)continue
m=b3.j(b8,o)
if(!B.b.v(b4,new A.hA(m,b6,b9)))continue
l=A.cK(m)
k=m.gby()
p.q(0,o,l>0?k*(n/l):k)
s.m(0,o)
B.b.m(r,m.a)}j=A.f([],t.q)
i=p.$ti
h=new A.af(p,i.i("af<2>")).V(0,0,new A.hB(),q)
for(q=b4.length,g=!b5,i=i.i("b8<1,2>"),f=t.Y,e=0;e<b4.length;b4.length===q||(0,A.y)(b4),++e){d=b4[e]
c={}
b=d.f
if(!(b>0)){a=d.e
if(a!=="by_spend")a=a==="combo_spend"
else a=!0
b=a?B.c.av(b-d.w,0,1/0):0}if(b<=0)continue
a0=A.f([],f)
for(a=new A.b8(p,p.r,p.e,i),a1=d.c,a2=0;a.l();){a3=a.d
a4=a3.b
if(a4<=0)continue
a5=a3.a
m=b3.j(b8,a5)
if(!(A.iz(m,d)&&A.aE(m,a1,d,b6,b9,!1)))continue
a2+=a4
B.b.m(a0,a5)}a6=b5?B.c.ar(a2,b):0
c.a=a6
if(g&&a2+d.w>=b)a=c.a=1
else{a=!1
if(b5)if(a6<1){a=d.w
a=a>0&&a2+a>=b}if(a){c.a=1
a=1}else a=a6}if(a<1)continue
a7=b*a
for(a=a0.length,a8=0;a8<a0.length;a0.length===a||(0,A.y)(a0),++a8){a9=a0[a8]
if(a7<=0)break
b0=p.j(0,a9)
if(b0==null)b0=0
if(b0<=0)continue
b1=Math.min(b0,a7)
p.q(0,a9,b0-b1)
a7-=b1}if(d.gW()>0)b2=d.gW()
else{a=d.ay
b2=a>0?a:0}a=d.cy
a1=A.v(a)
a4=a1.i("C<1,T>")
A.n(new A.C(a,a1.i("T(1)").a(new A.hC(c)),a4),a4.i("x.E"))
a=c.a
B.b.m(j,new A.I(d,a,a,b2*a,A.mQ(d,a,b2),r,h))
if(g)break}return new A.d5(s,j)},
lz(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l={},k=new A.iN(f,c,a,b,g)
l.a=null
if(d==null)l.a=0
else{if(A.eA(g)!=="consuming"&&A.ly(e))s=d>1?d:0
else s=a&&d>0?d:0
l.a=s}r=new A.iJ(l)
l.b=r.$1(k.$1(e))
r=new A.iM(l,r)
if(A.eA(g)!=="consuming"){q=f!=null&&J.at(f.f)?f.f:c
p=A.pZ(q,e)
if(p.gS(p)){o=J.bX(e,new A.iK(p))
o=A.n(o,o.$ti.i("d.E"))
r.$1(k.$1(o))}n=A.pT(q,e)
if(n.gS(n)){m=A.pY(q,e,n)
if(m.a!==0){r.$1(k.$2$generalAcceptedLines(e,n))
o=J.bX(e,new A.iL(m))
o=A.n(o,o.$ti.i("d.E"))
r.$1(k.$1(o))}}}return l.b},
pZ(a,b){var s,r,q=new A.j8(),p=J.a7(b),o=p.X(b,new A.j6(q)),n=A.n(o,o.$ti.i("d.E"))
if(n.length===0)return B.k
s=A.H(t.N)
for(p=p.gu(b),o=J.a7(a);p.l();){r=p.gn()
if(!q.$1(r)||B.b.h(n,r))continue
if(o.v(a,new A.j7(r,b,n)))s.m(0,r.a)}return s},
pD(a){var s
t.p.a(a)
s=!1
if(!a.ga8())if(a.gO()||a.e==="by_spend")if(A.bE(a))s=!(a.fx==null&&a.fr===!1&&a.gac())
return s},
mU(a){var s
t.p.a(a)
if(!a.ga8())s=(a.gO()||a.e==="by_spend")&&a.gac()&&!A.bE(a)
else s=!1
return s},
mT(a){var s=a.d?1:0
return""+s+"|"+B.a.k(a.e)+"|"+A.z(a.a)},
pT(a,b){var s,r,q=J.a7(b),p=q.X(b,A.tv()),o=A.n(p,p.$ti.i("d.E"))
if(o.length===0||!q.v(b,A.tx()))return B.k
s=A.H(t.N)
for(q=J.F(a);q.l();){p=q.gn()
if(!p.d)continue
r="1|"+B.a.k(p.e)+"|"+A.z(p.a)
if(s.h(0,r))continue
if(B.b.v(o,new A.iF(p,b)))s.m(0,r)}return s},
pY(a,b,c){var s,r,q,p,o,n,m,l,k=A.H(t.N)
for(s=J.F(b),r=J.a7(a);s.l();){q=s.gn()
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
if(p||n)p=(q.gap()>0||q.gb2()>0)&&!A.bE(q)
else p=m}else p=m
if(!p)continue
if(r.v(a,new A.j0(c,q,b)))k.m(0,q.a)}return k},
lA(a){return J.os(a,0,new A.iW(),t.i)},
lw(a){var s,r,q,p,o,n,m
for(s=a.a,r=s.cy,q=r.length,p=0,o=0;o<q;++o){n=r[o].d
if(n>p)p=n}for(r=s.dx,q=r.length,o=0;o<q;++o){m=r[o]
if(m.gbx()>p)p=m.gbx()}if(p>0)return p
r=s.ay
if(r>0)return r
return s.gW()>0?s.gW():0},
iz(a,b){var s,r,q,p,o,n,m=B.a.k(a.e)
if(m.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.v(s,new A.iA(m)))return!0
if(B.b.v(s,new A.iB(m)))return!0}r=A.z(a.a)
if(r.length===0)return!1
if(B.b.v(b.as,new A.iC(r)))return!0
if(A.lx(a,b,null))return!0
if(b.fx==null&&b.fr===!1&&b.gac())return!1
s=A.n(b.y,t.N)
q=B.a.k(b.c)
if(q.length!==0&&B.a.a5(q,A.e("\\s+",!0,!1)).length<=3)s.push(q)
for(q=s.length,p=0;p<s.length;s.length===q||(0,A.y)(s),++p){o=A.z(s[p])
if(o.length>=3)n=A.O(r,o,0)
else n=!1
if(n)return!0}return!1},
pS(a){t.p.a(a)
return a.e!=="by_quantity"&&a.f>0},
q_(a,b,c){var s,r,q=J.a7(a),p=q.V(a,0,new A.j9(),t.i),o=J.bX(b,A.nP()),n=A.n(o,o.$ti.i("d.E"))
o=c==="consuming"
if(o&&n.length===0)return new A.cb(0,p)
for(q=q.gu(a),s=0;q.l();){r=q.gn()
if(o?B.b.v(n,new A.ja(r)):r.d)s+=r.gby()}return new A.cb(s,p)},
pN(a,b){var s,r,q=J.bX(b,new A.im()),p=A.n(q,q.$ti.i("d.E"))
if(p.length===0)return a
q=A.f([],t.c)
for(s=J.F(a);s.l();){r=s.gn()
if(r.d&&!B.b.v(p,new A.io(r)))q.push(r.ah(!1))
else q.push(r)}return q},
mQ(a,b,c){var s,r
if(b<=1)return a.ax
if(a.at==="voucher"||c>0){s=c*b
r=s===B.c.aE(s)?B.c.C(s):s
return""+b+" \xd7 "+a.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(r)+" \u062c\u0646\u064a\u0647)"}return""+b+" \xd7 "+a.ax},
pL(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=J.Y(a)
if(g.gK(a))return a
s=c>0?c:0
if(s<=0)return a
if(g.V(a,0,new A.ij(),t.S)<=s)return a
r=A.bC(a,!0,t.E)
B.b.a4(r,new A.ik())
q=A.f([],t.q)
for(g=r.length,p=s,o=0;o<r.length;r.length===g||(0,A.y)(r),++o){n=r[o]
if(p<=0)break
m=n.b
m=m>0?m:1
if(m<=p){B.b.m(q,n)
p-=m
continue}l=n.a
if(l.gW()>0)k=l.gW()
else{j=l.ay
k=j>0?j:0}j=l.cy
i=A.v(j)
h=i.i("C<1,T>")
A.n(new A.C(j,i.i("T(1)").a(new A.il(p)),h),h.i("x.E"))
B.b.m(q,new A.I(l,p,n.c,k*p,A.mQ(l,p,k),n.r,n.w))
p-=p}return q},
pG(a,b,c,d,e,f,g){var s,r=new A.ho(d,f,c,e,a,b,g),q=A.mM()
if(q==null||J.dr(e))return r.$0()
s=f!=null&&J.at(f.f)?f.f:c
if(J.dr(s))return r.$0()
return q.d1(A.pV(a,b,s,d,f,g),e,r)},
pV(a,b,c,d,e,f){var s,r,q,p,o,n,m=null,l=a?"M1":"M0"
l=l+(b?"C1":"C0")+"|"+f
if(d!=null){s=A.n(d,A.r(d).c)
B.b.al(s)
l=l+"|G"+B.f.Z(s,m)}l=e==null?l+"|R-":l+"|R"+A.j(e.c)+"|"+B.f.Z(e.ch,m)+B.f.Z(e.CW,m)
for(s=J.F(c);s.l();l=r){r=s.gn()
q=B.f.Z(r.a,m)
p=r.b
o=r.c
n=r.d?1:0
r=l+"|P"+q+","+A.j(p)+","+o+","+n+","+B.f.Z(r.e,m)+","+A.j(r.f)+","+A.j(r.r)+","+A.j(r.w)}return l.charCodeAt(0)==0?l:l},
pF(g7,g8,g9,h0,h1,h2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6=J.Y(h0)
if(g6.gK(h0))return A.f([],t.q)
s=h1!=null
r=s&&J.at(h1.f)?h1.f:g9
q=t.N
p=A.H(q)
if(s){o=h1.CW
if(o.length!==0)p.B(0,o)
o=B.a.k(h1.ch)
if(o.length!==0)p.m(0,o)}o=J.Y(r)
if(o.gK(r)){n=A.pW(g7,h0,h1)
g6=t.q
return n!=null?A.f([n],g6):A.f([],g6)}m=A.S(q,t.L)
l=t.S
k=A.S(q,l)
for(j=g6.gu(h0);j.l();){i=A.id(j.gn())
if(i!=null){h=k.j(0,i)
k.q(0,i,(h==null?0:h)+1)}}for(g6=g6.gu(h0);g6.l();){j=g6.gn()
g=A.mO(j)
f=A.id(j)
h=f==null
if(!h){e=k.j(0,f)
d=(e==null?0:e)>1}else d=!1
if(d)c=f
else if(A.O(g,"_family",0))c=g
else{h=h?g:f
c=h}J.oo(m.aD(c,new A.hp()),j)}b=A.f([],t.q)
a=A.H(q)
a0=A.hf(h0)
a1=A.S(l,l)
for(a2=0;a2<o.gp(r);++a2)a1.q(0,a2,A.cK(o.j(r,a2)))
for(g6=new A.ax(m,m.r,m.e,m.$ti.i("ax<2>")),j=t.Y,h=t.s,e=t.p;g6.l();){a3=g6.d
a4=J.a7(a3)
a5=a4.v(a3,new A.hq())
if(a5&&A.eA(h2)==="consuming"){a6=A.pH(g7,a0,a3,r,h0,a1)
B.b.B(b,a6.b)
for(a3=a6.a,a4=A.r(a3),a7=new A.aF(a3,a3.r,a4.i("aF<1>")),a7.c=a3.e,a4=a4.c;a7.l();){a3=a7.d
a1.q(0,a3==null?a4.a(a3):a3,0)}continue}if(a5){a8=A.bC(a3,!0,e)
B.b.a4(a8,new A.hr())
a9=a4.X(a3,new A.hs()).gp(0)>1
if(a9){b0=A.bC(a3,!0,e)
B.b.a4(b0,new A.ht())}else{b0=A.bC(a3,!0,e)
B.b.a4(b0,A.tw())}b1=A.H(l)
for(a3=b0.length,a4=!a9,b2=null,b3=null,b4=0;b4<b0.length;b0.length===a3||(0,A.y)(b0),++b4){b5=b0[b4]
a7=b3==null
b6=!a7
if(b6&&b5.f>=b3)continue
b7=b5.e
b8=b7!=="combo_spend"
if(b8)b9=b5.x==="AND"&&b5.y.length>1
else b9=!0
if(b9&&b5.y.length!==0){c0=A.H(q)
for(b9=b5.y,c1=b5.Q,c2=b5.as,c3=b5.dy,c4=c3!=null,a2=0;a2<o.gp(r);++a2){c5=o.j(r,a2)
c6=a1.j(0,a2)
if((c6==null?0:c6)>0){c7=A.z(c5.a)
for(c8=b9.length,c9=c5.e,d0=c9.length!==0,d1=0;d1<b9.length;b9.length===c8||(0,A.y)(b9),++d1){d2=b9[d1]
d3=A.z(d2)
d4=d0&&B.b.h(c1,B.a.k(c9))
if(A.O(c7,d3,0)||d4)if(A.O(c7,d3,0)||A.bk(c7,b9).h(0,d3))c0.m(0,d2)
else if(d4){if(c4){d5=B.b.h(c3.x,d2)
if(d5)c0.m(0,d2)}else{d6=c2.length
d7=0
for(;;){if(!(d7<c2.length)){d5=!1
break}d8=A.z(c2[d7])
if(A.O(d8,d3,0)){c0.m(0,d2)
d5=!0
break}c2.length===d6||(0,A.y)(c2);++d7}}if(!d5)if(!A.O(c7,"\u0633\u064a\u062c",0))d6=A.O(c7,"\u0643\u0644\u0648\u0633",0)||d3.length<=4
else d6=!0
else d6=!1
if(d6)c0.m(0,d2)}}}}if(!B.b.ai(b9,new A.hu(c0)))continue}d9=A.f([],j)
for(b9=b5.c,e0=0,e1=0,a2=0;a2<o.gp(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.aE(c5,b9,b5,a0,h0,!0)){e3=A.cK(c5)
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
e6=b7?B.c.av(b5.f-b5.w,0,1/0):0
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
f1=f0>0?B.c.ar(e0+a7,f0):1
e9.a=f1
if(f1<1){e9.a=1
a7=b7}else a7=f1}else a7=b7
f2=b5.f
f3=f2>0?f2:e6
b2=B.c.av(e0-(e5&&a4?e0:f3*a7),0,1/0)
b1.B(0,d9)
if(b5.gW()>0)f4=b5.gW()
else{b7=b5.ay
f4=b7>0?b7:0}f5=f4*a7
a7=b5.cy
b7=A.v(a7)
b8=b7.i("C<1,T>")
A.n(new A.C(a7,b7.i("T(1)").a(new A.hv(e9)),b8),b8.i("x.E"))
a7=e9.a
if(a7>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aE(f5)?B.c.C(f5):f5
f7=""+e9.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a7+" \xd7 "+b5.ax
else f7=b5.ax
a.m(0,b9)
f8=A.f([],h)
for(a7=d9.length,d1=0;d1<d9.length;d9.length===a7||(0,A.y)(d9),++d1)B.b.m(f8,o.j(r,d9[d1]).a)
B.b.m(b,new A.I(b5,e9.a,e1,f5,f7,f8,e0))
if(a9){if(b6)break
b3=f2}if(b2<=0)break}}for(a3=b1.$ti,a4=new A.aF(b1,b1.r,a3.i("aF<1>")),a4.c=b1.e,a3=a3.c;a4.l();){a7=a4.d
a1.q(0,a7==null?a3.a(a7):a7,0)}}else{b0=A.bC(a3,!0,e)
B.b.a4(b0,new A.hw())
for(a3=b0.length,b4=0;b4<b0.length;b0.length===a3||(0,A.y)(b0),++b4){b5=b0[b4]
d9=A.f([],j)
for(a4=b5.c,f9=0,a2=0;a2<o.gp(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.aE(c5,a4,b5,a0,h0,!0)){f9+=e2
B.b.m(d9,a2)}}a4=b5.d
if(a4>0&&f9>=a4){g0={}
g0.a=1
a7=1
if(g7){f1=g0.a=B.d.ar(f9,a4)
if(f1<1)g0.a=1
else a7=f1}g1=a7*a4
for(a4=d9.length,g2=g1,d1=0;d1<d9.length;d9.length===a4||(0,A.y)(d9),++d1){g3=d9[d1]
if(g2<=0)break
g4=a1.j(0,g3)
if(g4==null)g4=0
g5=Math.min(g4,g2)
a1.q(0,g3,g4-g5)
g2-=g5}if(b5.gW()>0)f4=b5.gW()
else{a4=b5.ay
f4=a4>0?a4:0}f5=f4*g0.a
a4=b5.cy
a7=A.v(a4)
b7=a7.i("C<1,T>")
A.n(new A.C(a4,a7.i("T(1)").a(new A.hx(g0)),b7),b7.i("x.E"))
a4=g0.a
if(a4>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aE(f5)?B.c.C(f5):f5
f7=""+g0.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a4+" \xd7 "+b5.ax
else f7=b5.ax
a.m(0,b5.a)
f8=A.f([],h)
for(a4=d9.length,d1=0;d1<d9.length;d9.length===a4||(0,A.y)(d9),++d1)B.b.m(f8,o.j(r,d9[d1]).a)
B.b.m(b,new A.I(b5,g0.a,g1,f5,f7,f8,0))}}}}return b},
cK(a){var s,r,q,p,o,n,m,l,k,j,i=a.c
i=i>0?i:1
s=A.z(a.a)
r=B.a.k(a.e)
if(r.length!==0&&B.aN.h(0,r))return i*2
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
mP(a){var s,r=A.r(a),q=r.i("b5<1,b>"),p=q.i("u<d.E>"),o=A.bB(new A.u(new A.b5(a,r.i("b(1)").a(new A.hl()),q),q.i("l(d.E)").a(new A.hm()),p),p.i("d.E"))
p=A.r(o)
q=p.i("u<1>")
s=A.bB(new A.u(o,p.i("l(1)").a(new A.hn()),q),q.i("d.E"))
return s.a!==0?s:o},
e0(a){var s,r,q=A.z(a),p=A.e("(?:\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0643\u0648\u0628\u0648\u0646|\u062e\u0635\u0645|\u0645\u0628\u0644\u063a|voucher|\u0643\u0627\u0634 \u0628\u0627\u0643|\u0643\u0627\u0634)\\s*\\d+",!0,!1)
q=A.p(q,p,"")
p=A.e("\\d+\\s*(?:\u062c\\.\u0645|\u062c\\s*\\.\\s*\u0645|\u062c\u0646\u064a\u0647|\u062c\u0646\u064a\u0647\u0627|\u062c|egp|le)\\b",!0,!1)
q=A.p(q,p,"")
s=$.o1().G(q)
if(s!=null){p=s.b
if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
return A.fH(p,null)}r=$.o2().G(q)
if(r!=null){p=r.b
if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
return A.fH(p,null)}return null},
lu(a,b){var s,r,q,p=a!=null
if(p)s=a.e==="by_spend"||a.f>0
else s=!1
if(s)return null
s=A.e("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)[^\\)]*\\)",!0,!1)
r=A.e0(A.p(b,s,""))
if(r!=null)return r
if(p&&a.b.length!==0){q=A.z(B.b.gE(B.a.a5(a.b,A.e("(?:->|=>|\u2192|\u0627\u062d\u0635\u0644|\u0648\u0627\u062d\u0635\u0644|\u0627\u0643\u0633\u0628|\u0648\u0627\u0643\u0633\u0628|\u0647\u062f\u064a\u0647|\u0647\u062f\u064a\u0629|\u0645\u062c\u0627\u0646\u0627|\u0645\u062c\u0627\u0646\u0627\u064b|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0643\u0648\u0628\u0648\u0646|voucher)",!0,!1))))
p=A.e("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*\\d{2,4}\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1)
return A.e0(A.p(q,p,""))}return null},
pA(a,b){var s=a==null?null:a.b,r=A.z((s==null?"":s)+" "+b),q=A.e("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*(\\d{2,4})\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1).G(r)
if(q!=null){s=q.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString
return A.fH(s,null)}return null},
bk(a,b){var s,r,q=A.z(a),p=t.N,o=A.H(p),n=J.Y(b),m=n.gS(b)
if(m){m=A.bB(B.n,p)
m.B(0,n.ae(b,new A.hi(),p).X(0,new A.hj()))
s=m}else s=B.n
for(p=s.gu(s),n=t.s;p.l();){r=A.z(p.gn())
if(r.length===0)continue
if(r==="\u0627\u0643\u0633"||r==="axe"){if(B.b.v(A.f(q.split(" "),n),new A.hk()))o.m(0,r)}else if(A.O(q,r,0))o.m(0,r)}return o},
bE(a){var s
if(a.fx!=null)return!0
if(!A.lv(a))return!0
s=A.z(a.b)+" "+A.z(a.c)
if(B.b.v(B.a1,new A.iD(s)))return!0
return B.B.v(0,new A.iE(s))},
pR(a){if(!A.bE(a))return!1
return Math.max(a.gap(),a.gb2())>=20},
pQ(a){if(a.ga8())return!1
if(!(a.gO()||a.e==="by_spend"))return!1
if(a.gap()===0)return!1
return!A.bE(a)},
lt(a,b){var s,r,q,p,o=B.a.k(a.e)
if(o.length===0)return!1
s=b.Q
r=A.v(s)
q=r.i("C<1,b>")
q=new A.C(s,r.i("b(1)").a(new A.hc()),q).R(0,q.i("l(x.E)").a(new A.hd()))
p=A.n(q,q.$ti.i("d.E"))
if(b.gap()===0)return!1
if(B.b.h(p,o))return!1
if(B.b.v(p,new A.he(o)))return!1
return!0},
bF(a,b){var s,r,q=B.a.k(a.e)
if(q.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.v(s,new A.iG(q)))return!0
if(B.b.v(s,new A.iH(q)))return!0}r=A.z(a.a)
return r.length!==0&&B.b.v(b.as,new A.iI(r))},
e1(a,b,c,d,e){return A.pP(a,b,c,d,e)},
pP(c6,c7,c8,c9,d0){var s=0,r=A.ch(t.dl),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5
var $async$e1=A.ck(function(d1,d2){if(d1===1){o.push(d2)
s=p}for(;;)A:switch(s){case 0:c3={}
if(c6.length===0||J.dr(c7)){q=c7
s=1
break}if(!B.b.v(c8,new A.ip())){q=c7
s=1
break}m=t.S
l=t.h
k=A.S(m,l)
j=A.S(m,l)
if(d0==null){l=A.f([],t.s)
for(i=c6.length,h=0;h<c6.length;c6.length===i||(0,A.y)(c6),++h){g=c6[h]
if(B.a.k(g.b).length!==0)l.push(g.a)}d0=A.mq(l)}f=A.H(m)
e=A.H(m)
d=A.H(m)
l=t.N
c=A.S(l,l)
for(i=c6.length,h=0;b=c6.length,h<b;c6.length===i||(0,A.y)(c6),++h){g=c6[h]
b=B.a.k(g.b)
if(b.length!==0)c.aD(b,new A.iq(g))}i=A.H(l)
for(h=0;h<c6.length;c6.length===b||(0,A.y)(c6),++h){a=B.a.k(c6[h].b)
if(a.length!==0)i.m(0,a)}for(b=J.Y(c7),a=t.s,a0=0;a0<b.gp(c7);++a0){a1=b.j(c7,a0)
a2=B.a.k(a1.e)
a3=i.h(0,a2)?null:a1.gbF()
a4=a3==null
a5=!a4
if(a5)d.m(0,a0)
a6=a1.a
if(B.a.k(a6).length===0)continue
if(a5)a2=""
if(a2.length!==0){if(i.h(0,a2))continue
a7=A.f1(a6,c6,!1,!1,B.L)
a4=!1
if(a7.length===1)if(!A.mo(a2))if(A.mo(B.b.gaP(a7)))if(!A.oR(a2,B.b.gaP(a7)))a4=A.oQ(a2,B.b.gaP(a7))&&B.b.v(c6,new A.ir(a7,a1))
else a4=!0
if(a4){k.q(0,a0,a7)
f.m(0,a0)}continue}a7=A.f1(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.mn(a6,c6,d0)
if(a7.length!==0)e.m(0,a0)}a8=a7.length===0?a1.gcu():null
a5=a8==null
if(!a5){a6=a8.a
a7=A.f1(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.mn(a6,c6,d0)
if(a7.length!==0)e.m(0,a0)}a9=A.f([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.y)(a7),++h){g=a7[h]
b1=B.a.D(g,"name:")?B.a.I(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.mp(a6,b1==null?"":b1))a9.push(g)}a7=a9}a4=a4?"":a3
a5=a5?null:a8.b
a4=A.ln([a4,a5==null?"":a5],l)
a5=a4.$ti
a6=new A.aF(a4,a4.r,a5.i("aF<1>"))
a6.c=a4.e
a5=a5.c
while(a6.l()){a4=a6.d
if(a4==null)a4=a5.a(a4)
if(a4.length===0)continue
a9=A.f([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.y)(a7),++h){g=a7[h]
b1=B.a.D(g,"name:")?B.a.I(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.oP(a4,b1==null?"":b1))a9.push(g)}a7=a9}if(!e.h(0,a0)&&B.b.ai(a7,new A.is(a8,a1,c)))continue
a4=A.f([],a)
for(a5=a7.length,h=0;h<a7.length;a7.length===a5||(0,A.y)(a7),++h){g=a7[h]
if((B.a.D(g,"name:")?B.a.I(g,5):null)==null)a4.push(g)}a5=a4.length
if(a5!==0&&a5<=30)k.q(0,a0,a4)
a5=a7.length
if(a5!==a4.length&&a5<=30)j.q(0,a0,a7)}if(k.a===0&&j.a===0){q=c7
s=1
break}b2=new A.iv(c)
i=t.c
a=A.f([],i)
a4=A.H(l)
for(a5=k.$ti,a6=a5.i("ax<2>"),a9=new A.ax(k,k.r,k.e,a6);a9.l();)for(b0=J.F(a9.d);b0.l();)a4.m(0,A.h(b0.gn()))
a4=A.bf(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
a.push(b2.$1(b0==null?a9.a(b0):b0))}c3.a=c8
s=A.dZ(c8)?3:4
break
case 3:a4=A.n(a,t.O)
for(a9=new A.b9(k,k.r,k.e,a5.i("b9<1>"));a9.l();)a4.push(b.j(c7,a9.d))
n=a4
b3=c9==null?80:c9
if(J.a1(n)>b3){q=c7
s=1
break}a4=A.H(l)
for(a9=a.length,h=0;h<a.length;a.length===a9||(0,A.y)(a),++h){a1=a[h]
b0=a1.e
a4.m(0,b0.length!==0?b0:"name:"+a1.a)}i=A.f([],i)
a=A.H(l)
for(a9=j.$ti,b0=new A.ax(j,j.r,j.e,a9.i("ax<2>"));b0.l();)for(b1=J.F(b0.d);b1.l();)a.m(0,A.h(b1.gn()))
a=A.bf(a,a.r,a.$ti.c)
b0=a.$ti.c
while(a.l()){b1=a.d
if(b1==null)b1=b0.a(b1)
if(!a4.h(0,b1))i.push(b2.$1(b1))}for(a=new A.b9(j,j.r,j.e,a9.i("b9<1>"));a.l();){a4=a.d
if(!k.a2(a4))i.push(b.j(c7,a4))}if(J.a1(n)+i.length>b3)j.aw(0)
else J.op(n,i)
if(k.a===0&&j.a===0){q=c7
s=1
break}p=6
c5=c3
s=9
return A.bp(A.c5(c8,n),$async$e1)
case 9:c5.a=d2
p=2
s=8
break
case 6:p=5
c4=o.pop()
q=c7
s=1
break
s=8
break
case 5:s=2
break
case 8:case 4:i=A.f([],t.n)
for(b=J.F(c3.a);b.l();){a=b.gn()
if(a.gap()>0||a.gb2()>0)i.push(a)}b=t.O
a=A.S(l,b)
a4=A.H(l)
for(a6=new A.ax(k,k.r,k.e,a6);a6.l();)for(a9=J.F(a6.d);a9.l();)a4.m(0,A.h(a9.gn()))
for(a6=j.$ti,a9=new A.ax(j,j.r,j.e,a6.i("ax<2>"));a9.l();)for(b0=J.F(a9.d);b0.l();)a4.m(0,A.h(b0.gn()))
a4=A.bf(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
if(b0==null)b0=a9.a(b0)
a.q(0,b0,b2.$1(b0))}b5=new A.iw(A.S(l,t.u),a,i)
b6=new A.iu(c3,A.hf(c3.a))
b7=A.n(c7,b)
m=A.bB(new A.aQ(k,a5.i("aQ<1>")),m)
m.B(0,new A.aQ(j,a6.i("aQ<1>")))
m=A.n(m,A.r(m).c)
B.b.al(m)
l=m.length
b8=!1
h=0
for(;h<m.length;m.length===l||(0,A.y)(m),++h){a0=m[h]
a7=k.j(0,a0)
b9=a7==null?null:A.mm(a7,b5)
c0=f.h(0,a0)
if(b9==null&&!c0&&j.a2(a0)){b=j.j(0,a0)
b.toString
b9=A.mm(b,b5)}if(b9==null)continue
if(c0){if(!(a0>=0&&a0<b7.length)){q=A.a(b7,a0)
s=1
break A}if(B.b.v(i,new A.it(b7[a0].br(""))))continue}c1=B.a.D(b9,"name:")?B.a.I(b9,5):null
b=b7.length
if(c1!=null){if(!(a0>=0&&a0<b)){q=A.a(b7,a0)
s=1
break A}b=b7[a0]
a=d.h(0,a0)?"":null
a4=e.h(0,a0)?"catalog_guess":"catalog_name_fill"
if(!(a0<b7.length)){q=A.a(b7,a0)
s=1
break A}c2=b.dv(a,a4,!0,c1,b7[a0].a)}else{if(!(a0>=0&&a0<b)){q=A.a(b7,a0)
s=1
break A}b=b7[a0]
if(c0)a="catalog_digit_fix"
else a=e.h(0,a0)?"catalog_guess":"catalog_fill"
if(c0||d.h(0,a0)){if(!(a0<b7.length)){q=A.a(b7,a0)
s=1
break A}a4=B.a.k(b7[a0].e)}else a4=null
c2=b.ds(b9,a4,a,!0)}if(!(a0>=0&&a0<b7.length)){q=A.a(b7,a0)
s=1
break A}if(b6.$2(b7[a0],c2))continue
B.b.q(b7,a0,c2)
b8=!0}q=b8?b7:c7
s=1
break
case 1:return A.cf(q,r)
case 2:return A.ce(o.at(-1),r)}})
return A.cg($async$e1,r)},
pO(a,b){if(!A.bE(b))return!1
return!A.lt(a,b)},
lB(a,b,c){var s,r,q,p,o,n,m,l,k=b.fx
if(k==null||k.a!=="all_company_except"||c==null)return!1
s=A.f([],t.n)
for(r=k.b,r=A.cA(r,A.v(r).c),r=A.bf(r,r.r,A.r(r).c),q=J.a7(c),p=r.$ti.c;r.l();){o=r.d
o=q.X(c,new A.j2(o==null?p.a(o):o))
n=A.n(o,o.$ti.i("d.E"))
if(n.length===0||B.b.gE(n)===b)return!1
B.b.m(s,B.b.gE(n))}if(s.length===0)return!1
r=A.e("[\\p{L}\\p{N}]",!0,!0)
q=A.z(a.a)
m=r.b.test(q)
if(!A.bF(a,b))l=a.d&&m
else l=!0
if(!l)return!1
return!B.b.v(s,new A.j3(a,B.a.k(a.e)))},
lx(a,b,c){var s,r,q,p,o,n=b.fy
if(n==null||!a.d)return!1
s=a.a
r=A.cL(s)
if(r.length===0)return!1
q=n.a
p=A.v(q)
o=p.i("C<1,b>")
if(!new A.C(q,p.i("b(1)").a(A.m0()),o).R(0,o.i("l(x.E)").a(new A.ih())).v(0,new A.ii(r)))return!1
return!A.pX(s,A.pK(c==null?A.f([b],t.n):c))},
pK(a){var s,r,q,p,o=A.f([],t.s)
for(s=J.F(a);s.l();){r=s.gn()
B.b.B(o,r.y)
q=r.dy
B.b.B(o,q!=null?q.f:r.as)
p=B.a.k(r.c)
if(p.length!==0)B.b.m(o,p)
p=r.fx
p=p==null?null:p.c
B.b.B(o,p==null?B.h:p)
r=r.fy
r=r==null?null:r.a
B.b.B(o,r==null?B.h:r)}return o},
pX(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.cL(a)
if(g.length===0)return!1
s=A.v(b)
r=s.i("C<1,b>")
r=new A.C(b,s.i("b(1)").a(A.m0()),r).R(0,r.i("l(x.E)").a(new A.iX()))
q=A.n(r,r.$ti.i("d.E"))
p=new A.iZ(q)
for(s=" "+g+" ",r=t.N,o=0;o<12;++o){n=B.al[o]
m=n.b
l=J.a9(m,A.m0(),r)
k=l.R(0,l.$ti.i("l(x.E)").a(new A.iY())).v(0,p)
m=A.n(m,r)
B.b.B(m,n.a)
l=m.length
j=!k
i=0
for(;i<m.length;m.length===l||(0,A.y)(m),++i){h=A.cL(m[i])
if(h.length===0)continue
if(A.O(s," "+h+" ",0)&&j&&!p.$1(h))return!0}}return!1},
lv(a){var s
if(a!=null)s=a.fx!=null||a.gac()||B.b.v(a.y,new A.i9())
else s=!1
return s},
aE(g6,g7,g8,g9,h0,h1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8="tresemme",e9="\u0633\u062a\u064a\u0643",f0="\u0627\u0633\u0628\u0631\u0627\u064a",f1="\u0628\u062e\u0627\u062e",f2="spray",f3="150 \u0645\u0644",f4="toothpaste",f5="nescafe",f6="\u062c\u0648\u0644\u062f",f7="\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648",f8="\u0634\u064a\u0643\u0648\u0644\u0627\u062a\u0629",f9="\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629",g0="\u0627\u063326",g1="\u0627\u0633-26",g2="\u0633\u064a\u0631\u064a\u0644\u0627\u0643",g3="\u062d\u0644\u064a\u0628 \u0627\u0637\u0641\u0627\u0644",g4=g8==null,g5=!g4
if(g5&&g8.fx!=null)return A.lB(g6,g8,h0)
if(g5&&g8.fx==null&&g8.fr===!1&&g8.gac())return A.bF(g6,g8)||A.lx(g6,g8,h0)
if(g5&&A.lx(g6,g8,h0))return!0
s=$.hh
if(s!=null&&g5&&A.mU(g8)&&s.h(0,A.mT(g6))&&!A.bF(g6,g8))return!1
r=!1
if(h1)if(g5){q=(g8.gO()||g8.e==="by_spend")&&g6.d&&A.pO(g6,g8)
r=q}if(r&&A.lv(g8)&&h0!=null&&J.a1(h0)>1)if(J.dq(h0,new A.hE(g8,g6,g9,h0))&&!A.aE(g6,g7,g8,g9,null,!1))r=!1
q=!1
if(!r)if(B.a.k(g7).length===0)if(g5)q=!g8.gac()&&g8.y.length===0
else q=!0
if(q)return!1
if(!g6.d){p=B.a.k(g6.e)
o=!1
if(p.length!==0)if(g5){q=g8.Q
if(q.length!==0)q=B.b.h(q,p)||B.b.v(q,new A.hF(p))
else q=o
o=q}if(g5){q=g8.as
n=q.length!==0&&B.b.v(q,new A.hG(g6))}else n=!1
if(!o&&!n)return!1}q=t.N
m=A.H(q)
if(g9!=null)m.B(0,g9)
if(g5)for(l=g8.y,k=l.length,j=0;j<l.length;l.length===k||(0,A.y)(l),++j)m.m(0,l[j])
i=g5&&h0!=null&&A.pQ(g8)&&A.lt(g6,g8)&&J.dq(h0,new A.hN(g8,g6,h0))
if(!i&&g5&&g8.as.length!==0){h=A.z(g6.a)
if(h.length!==0&&B.b.v(g8.as,new A.hO(h)))return!0}l=g6.e
p=B.a.k(l)
k=p.length
if(k!==0){if(g5&&g8.Q.length!==0){g=g8.Q
if(B.b.h(g,p))return!0
if(B.b.v(g,new A.hP(p)))return!0}if(k>=6&&B.a.h(g7,p))return!0
if(B.A.h(0,p))k=B.a.h(A.z(g7),"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"sunsilk")
else k=!1
if(k)return!0
if(B.z.h(0,p))k=B.a.h(A.z(g7),"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(A.z(g7),e8)
else k=!1
if(k)return!0}if(i)return!1
f=A.z(g6.a)
e=A.z(g7)
d=g5?A.z(g8.b):""
c=e+" "+d
b=A.H(q)
if(g5&&g8.y.length!==0)for(k=g8.y,g=k.length,j=0;j<k.length;k.length===g||(0,A.y)(k),++j){a=A.z(k[j])
if(a.length!==0)b.m(0,a)
b.B(0,A.bk(a,m))}else{b.B(0,A.bk(g7,m))
if(g5&&b.a===0)b.B(0,A.bk(g8.b,m))}a0=A.mP(b)
if(a0.a!==0){a1=a0.v(0,new A.hQ(A.bk(f,a0),f))
if(r)a2=(g4?null:g8.e)==="by_spend"
else a2=!1
if(!a1&&!a2)return!1}a3=A.e0(f)
a4=A.pA(g8,g7)
k=a4!=null
if(k&&a3!=null&&a4===a3)return!1
a5=A.lu(g8,g7)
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
b5=b6}if(g5)b7=(g8.gO()||g8.e==="by_spend")&&!g8.ga8()&&A.pR(g8)
else b7=!1
if(!b4)b8=b7&&b5
else b8=!0
if(!b5)b9=b7&&b4
else b9=!0
c0=!0
if(!B.a.h(c,"\u0634\u0627\u0645\u0628\u0648"))if(!B.a.h(c,"shampoo")){b6=A.e("\\b(sh|shmp|shamp)\\b",!0,!1)
b6=b6.b.test(c)
c0=b6}c1=!0
if(!B.a.h(c,"\u0645\u0639\u062c\u0648\u0646"))if(!B.a.h(c,f4)){if(!B.a.h(c,"\u0641\u0645"))if(!B.a.h(c,"oral"))b6=g5&&B.b.v(g8.y,new A.hR())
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
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")){if(!B.a.h(c,"nescafe gold"))c5=g5&&B.b.v(g8.y,new A.hS())
else c5=c6
c6=c5}if(!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,"\u0646\u0633\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0629"))c7=B.a.h(f,f6)||B.a.h(f,"gold")
else c7=!1
if(c6&&!c7)return!1
if(g5&&g8.as.length!==0){a8=t.U
c8=A.n(new A.u(A.f(f.split(" "),t.s),t.Q.a(new A.hT()),a8),a8.i("d.E"))
a8=A.v(c8)
c5=a8.i("u<1>")
c9=A.n(new A.u(c8,a8.i("l(1)").a(new A.hU()),c5),c5.i("d.E"))
d0=c8.length>=2&&c9.length>=2
for(a8=g8.as,c5=a8.length,j=0;j<a8.length;a8.length===c5||(0,A.y)(a8),++j){d1=A.z(a8[j])
d2=!0
if(f!==d1)if(!A.O(f,d1,0))d2=A.O(d1,f,0)
if(d2)return!0
if(c8.length>=2){d3=A.pJ(d1)
if(d0&&B.b.ai(c9,new A.hH(d3)))return!0
if(d3.a.a>=2&&d3.ai(0,new A.hI(c9)))return!0}}}d4=A.H(q)
if(g5&&g8.y.length!==0)for(g5=g8.y,q=g5.length,j=0;j<g5.length;g5.length===q||(0,A.y)(g5),++j){a=A.z(g5[j])
if(a.length!==0)d4.m(0,a)
d4.B(0,A.bk(a,m))}else if(g5){d4.B(0,A.bk(g8.b,m))
d4.B(0,A.bk(g7,m))}d5=A.mP(d4)
if(r)d6=(g4?null:g8.e)==="by_spend"
else d6=!1
if(d5.a!==0||d6){d7=A.bk(f,d5)
if(d5.a===0||d5.v(0,new A.hJ(d7,f))||d6){d8=c1||b9||b8||c0||c2||c3||c4
d9=!0
if(!(c1&&b0))if(!(b9&&a7)){if(!(b8&&a6))if(!(c0&&a9))if(!(c2&&b1))if(!(c3&&b2))g4=c4&&b3
else g4=d9
else g4=d9
else g4=d9
else g4=d9
d9=g4}if(!(d8&&!d9))if(!(k&&a3!=null&&a4===a3))if(!(g&&a3!=null&&a5!==a3))return!0}}if(l.length!==0){if(B.a.h(g7,p))return!0
if(B.A.h(0,p))g4=B.a.h(e,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"sunsilk")
else g4=!1
if(g4)return!0
if(B.z.h(0,p))g4=B.a.h(e,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(e,e8)
else g4=!1
if(g4)return!0}e0=A.e0(f)
g4=A.e("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)\\s*(?:-\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a))?\\s*\\)",!0,!1)
e1=B.a.a5(A.p(g7,g4,""),A.e("[|\u061b,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)|(\\s+\u0648\\s+)",!1,!1))
for(g4=e1.length,g5=t.s,q=t.Q,l=t.U,k=l.i("d.E"),g=!a6,j=0;j<e1.length;e1.length===g4||(0,A.y)(e1),++j){e2=A.z(e1[j])
if(e2.length===0)continue
e3=!0
if(!A.O(e2,"\u0631\u0648\u0644",0))if(!A.O(e2,"roll",0)){a8=A.O(e2,e9,0)
e3=a8}e4=!0
if(!A.O(e2,f0,0))if(!A.O(e2,f1,0)){if(!A.O(e2,f2,0))a8=A.O(e2,f3,0)
else a8=e4
e4=a8}if(a6&&b6&&e4&&!e3)continue
if(a7&&g&&e3&&!e4)continue
e5=A.e0(e2)
a8=e5==null
if(!a8&&e0!=null&&e5!==e0)continue
if(a8&&e0!=null){e6=A.lu(g8,g7)
if(e6!=null&&e6!==e0)continue}if(A.O(f,e2,0))return!0
e7=A.n(new A.u(A.f(e2.split(" "),g5),q.a(new A.hK()),l),k)
if(e7.length!==0){c8=A.n(new A.u(A.f(f.split(" "),g5),q.a(new A.hL()),l),k)
if(B.b.ai(e7,new A.hM(c8,f,m)))return!0}}return!1},
pC(a,b,c){var s,r,q,p,o,n
if(a===b)return!0
s=a.length
if(s===0||b.length===0)return!1
if(B.n.h(0,a)||B.n.h(0,b))return!1
for(r=A.bf(c,c.r,A.r(c).c),q=r.$ti.c;r.l();){p=r.d
o=A.z(p==null?q.a(p):p)
if(o.length!==0)p=a===o||b===o
else p=!1
if(p)return!1}if(0>=s)return A.a(a,0)
r=a[0]
q=b.length
if(0>=q)return A.a(b,0)
if(r!==b[0])return!1
if(s>=4&&q>=4)if(B.a.D(a,b)||B.a.D(b,a))return!0
n=A.pE(a,b)
if(Math.max(s,q)>=5&&n<=1)return!0
return!1},
pE(a,b){var s,r,q,p,o,n,m,l,k,j,i
if(a===b)return 0
s=a.length
if(s===0)return b.length
r=b.length
if(r===0)return s
q=r+1
p=t.S
o=A.aB(q,0,!1,p)
n=A.aB(q,0,!1,p)
for(m=0;m<=r;++m)B.b.q(o,m,m)
for(m=0;m<s;m=l){l=m+1
B.b.q(n,0,l)
for(k=0;k<r;k=i){j=a[m]===b[k]?0:1
i=k+1
B.b.q(n,i,Math.min(n[k]+1,Math.min(o[i]+1,o[k]+j)))}for(k=0;k<=r;++k)B.b.q(o,k,n[k])}return n[r]},
z(a){var s,r=$.hV.j(0,a)
if(r!=null)return r
s=A.pI(a)
if($.hV.a>=2e4)$.hV.aw(0)
$.hV.q(0,a,s)
return s},
pJ(a){var s,r,q=$.ia.j(0,a)
if(q!=null)return q
s=t.U
r=new A.cT(A.bB(new A.u(new A.u(A.f(a.split(" "),t.s),t.Q.a(new A.ib()),s),s.i("l(d.E)").a(new A.ic()),s.i("u<d.E>")),t.N),t.am)
if($.ia.a>=2e4)$.ia.aw(0)
$.ia.q(0,a,r)
return r},
pI(a){var s,r,q=null,p=B.a.k(A.b4(a,!1).toLowerCase()),o=A.e("[\\u064B-\\u0652\\u0640]",!0,!1)
p=A.p(p,o,"")
o=A.e("[\u0623\u0625\u0622]",!0,!1)
p=A.p(p,o,"\u0627")
p=A.p(p,"\u0649","\u064a")
p=A.p(p,"\u0629","\u0647")
p=A.p(p,"\u0624","\u0648")
o=t.gQ
s=t.ey
p=A.aK(A.aK(A.aK(A.aK(A.aK(A.aK(A.aK(A.aK(A.aK(A.p(p,"\u0626","\u064a"),A.e("(\\d+)\\s*(\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644\u0644|\u0645\u0644|\u062c\u0631\u0627\u0645|\u062c\u0645|\u0644\u062a\u0631|\u0643\u062c\u0645|g|ml|kg|l)",!0,!1),s.a(o.a(new A.hW())),q),A.e("\\b(1000|900|750|700|650|600|550|500|450|400|360|350|300|250|220|200|180|150|120|100|90|75|50)(\\d{2,4}\\.\\d{2})\\b",!0,!1),s.a(o.a(new A.hX())),q),A.e("(^|\\s)\u062f\\s+\u0631\\s+[\u0647\u0629]($|\\s)",!0,!1),s.a(o.a(new A.hY())),q),A.e("(^|\\s)\u0643\u0633\\s+(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e|\u0627\u064a\u0633|\u0628\u0644\u0627\u0643|\u062f\u0627\u0631\u0643|\u0627\u0641\u0631\u064a\u0643\u0627\u0646|\u0645\u0627\u0631\u064a\u0646|\u0627\u0628\u0648\u0644\u0648|\u0634\u064a\u0644|\u0634\u0627\u0631\u062c|\u062c\u0648\u0644\u062f|\u0643\u0648\u0644\u062f|\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646)",!0,!1),s.a(o.a(new A.i1())),q),A.e("(^|\\s)(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e)\\s+\u0643\u0633($|\\s)",!0,!1),s.a(o.a(new A.i2())),q),A.e("(^|\\s)(\u0627\u064a\u0633\\s*\u0634\u064a\u0644|\u0627\u064a\u0633\\s*\u062a\u0634\u064a\u0644|ice\\s*chill|\u0628\u0644\u0627\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|black\\s*temptation|\u062f\u0627\u0631\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|dark\\s*temptation|\u0627\u0641\u0631\u064a\u0643\u0627\u0646\\s*\u0643\u0648\u0644)",!0,!1),s.a(o.a(new A.i3())),q),A.e("(^|\\s)\u0632\\s+(\u0645\u0635\u0631\u064a|\u0645\u0635\u0631\u0649|\u0628\u0633\u0645\u062a\u064a|\u0628\u0633\u0645\u062a\u0649|\u0627\u0628\u064a\u0636|\u0623\u0628\u064a\u0636|\u062d\u0628\u0629|\u062d\u0628\u0647|\u0641\u0627\u062e\u0631|\u0627\u0635\u0641\u0631|\u0623\u0635\u0641\u0631|\u0637\u0628\u064a\u0639\u064a|\u0637\u0628\u064a\u0639\u0649|\u0627\u0644\u0636\u062d\u0649|\u0627\u0644\u0636\u062d\u064a|1|2|5)",!0,!1),s.a(o.a(new A.i4())),q),A.e("\\b\u0627\u0631\u0632\\b",!0,!1),s.a(o.a(new A.i5())),q),A.e("(^|\\s)\u0633\u064a\u062f\\s+(\u0645\u0646\u0638\u0641|\u0628\u0627\u0648\u062f\u0631|\u0628\u0648\u062f\u0631|\u0627\u0631\u0636\u064a\u0627\u062a|\u062d\u0645\u0627\u0645|\u0633\u0627\u0626\u0644|\u062a\u0648\u0627\u0644\u064a\u062a)",!0,!1),s.a(o.a(new A.i6())),q)
p=A.p(p,"\u0634\u0627\u0645\u0628\u0648\u0632\u064a\u062a","\u0634\u0627\u0645\u0628\u0648 \u0632\u064a\u062a")
p=A.p(p,"\u0628\u0644\u0633\u0645\u0632\u064a\u062a","\u0628\u0644\u0633\u0645 \u0632\u064a\u062a")
r=A.e("\\b\u062d\u0631\\b",!0,!1)
p=A.p(p,r,"\u062d\u0631\u064a\u0645\u064a")
r=A.e("\\b\u0631\u062c\\b",!0,!1)
p=A.p(p,r,"\u0631\u062c\u0627\u0644\u064a")
r=A.e("\u0631\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0644\\s*\u0623\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0623\u0648\u0646|roll\\s*on|roll-on|rollon|\u0631\u0648\u0648\u0644|\u0631\u0648\u0648\u0648\u0644",!0,!1)
p=A.p(p,r,"\u0631\u0648\u0644")
r=A.e("\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0628\u062e\u0627\u062e|body\\s*spray",!0,!1)
p=A.p(p,r,"\u0627\u0633\u0628\u0631\u0627\u064a")
r=A.e("\u0634\u0627\\s*\u0645\u0628\u0648|\u0634\u0627\\s*\u0645\u0628\u0648\u0627|\u0634\u0645\u0628\u0648|\u0634\u0627\u0645\u0628\u0648\u0627|shampoo",!0,!1)
p=A.p(p,r,"\u0634\u0627\u0645\u0628\u0648")
r=A.e("\u0635\u0627\\s*\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\\s*\u0646\u0633\u0644\u0643|\u0635\u0646\\s*\u0633\u064a\u0644\u0643|\u0635\u0646\\s*\u0633\u0644\u0643|\u0635\u0646\u0633\u0644\u0643|\u0635\u0627\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\u0646\u0633\u0644\u0643|sunsilk",!0,!1)
p=A.p(p,r,"\u0635\u0646\u0633\u064a\u0644\u0643")
r=A.e("\u062a\u0631\u064a\\s*\u0632\u064a\u0645[\u064a\u0647\u0649]|\u062a\u0631\u064a\\s*\u0633\u0645[\u064a\u0647\u0649]|\u062a\u0631\u0632\u064a\u0645[\u064a\u0647\u0649]|tresemme|treseme",!0,!1)
p=A.p(p,r,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")
r=A.e("\u0631\u064a\\s*\u0643\u0633\u0648\u0646\u0627|\u0631\u0643\\s*\u0633\u0648\u0646\u0627|rexona",!0,!1)
p=A.p(p,r,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")
r=A.e("\\baxe\\b",!0,!1)
p=A.p(p,r,"\u0627\u0643\u0633")
r=A.e("\\bclear\\b",!0,!1)
p=A.p(p,r,"\u0643\u0644\u064a\u0631")
r=A.e("\\bdove\\b",!0,!1)
p=A.p(p,r,"\u062f\u0648\u0641")
r=A.e("\u0633\u064a\\s*\u062c\u0646\u0627\u0644|\u0633\u062c\\s*\u0646\u0627\u0644|\\bsignal\\b",!0,!1)
p=A.p(p,r,"\u0633\u064a\u062c\u0646\u0627\u0644")
r=A.e("\u0643\u0644\u0648\u0633\\s*\u0627\u0628|\u0643\u0644\u0648\u0633\u0627\u0628|close\\s*up|closeup|close-up",!0,!1)
p=A.p(p,r,"\u0643\u0644\u0648\u0633 \u0627\u0628")
p=A.p(p,"\u0641\u064a\u0634\u0627\u0631","\u0641\u0634\u0627\u0631")
r=A.e("\u0627\u064a\u0632\u0649\\s*\u0628\u0627\u0633\u062a\u0627|\u0627\u064a\u0632\u064a\\s*\u0628\u0627\u0633\u062a\u0627|easy\\s*pasta",!0,!1)
p=A.p(p,r,"\u0627\u064a\u0632\u064a \u0628\u0627\u0633\u062a\u0627")
r=A.e("\u0645\u064a\u0646\u0649\\s*\u0634\u064a\u0641|\u0645\u064a\u0646\u064a\\s*\u0634\u064a\u0641|mini\\s*chef",!0,!1)
p=A.aK(A.aK(A.aK(A.aK(A.p(p,r,"\u0645\u064a\u0646\u064a \u0634\u064a\u0641"),A.e("(\\d+)\\s*(?:\u0643\u062c\u0645|\u0643\u064a\u0644\u0648|\u0643\u064a\u0644\u0648\u062c\u0631\u0627\u0645|\u0643|kg)(?!\\S)",!1,!1),s.a(o.a(new A.i7())),q),A.e("(\\d+)\\s*(?:\u062c\u0631\u0627\u0645|\u062c\u0645|g)(?!\\S)",!1,!1),s.a(o.a(new A.i8())),q),A.e("(\\d+)\\s*(?:\u0645\u0644\u0649|\u0645\u0644|ml)(?!\\S)",!1,!1),s.a(o.a(new A.hZ())),q),A.e("(\\d+)\\s*(?:\u0644\u062a\u0631|liter|l)(?!\\S)",!1,!1),s.a(o.a(new A.i_())),q)
p=A.p(p,"\u0627\u0644\u0635\u062d\u064a","\u0627\u0644\u0636\u062d\u064a")
p=A.p(p,"\u0627\u0644\u0635\u062d\u0649","\u0627\u0644\u0636\u062d\u064a")
if(B.a.h(p,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(p,"\u0627\u0643\u0633"))r=(B.a.h(p,"150 \u0645\u0644")||B.a.h(p,"150ml")||B.a.h(p,"150"))&&!B.a.h(p,"\u0627\u0633\u0628\u0631\u0627\u064a")&&!B.a.h(p,"\u0631\u0648\u0644")&&!B.a.h(p,"\u0633\u062a\u064a\u0643")
else r=!1
if(r)p=A.aK(p,A.e("(\u0631\u064a\u0643\u0633\u0648\u0646\u0627|\u0627\u0643\u0633)",!0,!1),s.a(o.a(new A.i0())),q)
o=A.e("([\u0648])\\1+",!0,!1)
p=A.p(p,o,"\u0648")
o=A.e("([\u064a])\\1+",!0,!1)
p=A.p(p,o,"\u064a")
o=A.e("([\u0627])\\1+",!0,!1)
p=A.p(p,o,"\u0627")
o=A.e("[^\\w\\s\\u0600-\\u06FF]",!0,!1)
p=A.p(p,o," ")
o=A.e("\\s+",!0,!1)
return B.a.k(A.p(p,o," "))},
mR(a,b){var s,r,q=B.a.k(a),p=A.e("^0\\d{13}$",!0,!1),o=p.b.test(q)?B.a.I(q,1):q
for(p=new A.a3(b,A.r(b).i("a3<1,2>")).gu(0);p.l();){s=p.d
r=s.b
if(B.a.k(r)===q||A.rT(o,r))return B.a.k(s.a)}return null},
pM(a,b){var s,r,q=B.a.k(b)
if(q.length===0)return a
s=A.cL(a)
r=A.cL(q)
if(r.length!==0&&B.a.h(" "+s+" "," "+r+" "))return a
return a+" "+q},
cL(a){var s,r
A.h(a)
s=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.p(a,s,"\u0627")
s=A.p(s,"\u0629","\u0647")
s=A.p(s,"\u0649","\u064a")
r=A.e("[^\\u0600-\\u06FFa-zA-Z0-9]+",!0,!1)
s=A.p(s,r," ")
r=A.e("\\s+",!0,!1)
return B.a.k(A.p(s,r," ")).toLowerCase()},
pB(a){var s,r,q,p,o,n,m=B.a.a5(a,A.e("[,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)",!1,!1)),l=t.s,k=A.f([],l)
for(s=m.length,r=t.Q,q=t.U,p=q.i("d.E"),o=0;o<m.length;m.length===s||(0,A.y)(m),++o){n=A.n(new A.u(A.f(A.z(m[o]).split(" "),l),r.a(new A.hg()),q),p)
B.b.B(k,n)}l=A.cA(k,t.N)
l=A.n(l,A.r(l).c)
return l},
mV(a){var s
if(a.gW()>0)return a.gW()
s=a.ay
if(s>0)return s
return B.b.V(a.cy,0,new A.j4(),t.i)},
mS(a,b){var s,r,q=t.p
q.a(a)
q.a(b)
s=A.mV(a)
r=A.mV(b)
q=s>0
if(q!==r>0)return q?-1:1
if(s!==r)return B.c.P(r,s)
return B.c.P(b.gU(),a.gU())},
ly(a){var s,r,q,p,o,n,m,l,k=t.N,j=t.S,i=A.S(k,j)
for(s=J.a7(a),r=s.gu(a);r.l();){q=A.id(r.gn())
if(q!=null){p=i.j(0,q)
i.q(0,q,(p==null?0:p)+1)}}o=A.S(k,j)
for(k=s.gu(a);k.l();){j=k.gn()
s=j.e
r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&j.f>0
else s=r
else s=r
if(!s)continue
n=A.mO(j)
q=A.id(j)
j=q==null
if(!j){s=i.j(0,q)
m=(s==null?0:s)>1}else m=!1
if(m)l=q
else if(A.O(n,"_family",0))l=n
else{j=j?n:q
l=j}j=o.j(0,l)
o.q(0,l,(j==null?0:j)+1)}return new A.af(o,o.$ti.i("af<2>")).v(0,new A.iy())},
id(a){var s,r,q,p,o,n,m=null
if(!a.gO()||a.ga8())return m
s=a.fx
if(s!=null){r=s.b
r=A.cA(r,A.v(r).c)
q=A.n(r,A.r(r).c)
B.b.al(q)
return"spend_pool_scope:"+s.a+":"+B.b.H(q,",")}r=a.dy
if(r!=null)return r.c>0&&r.e.length!==0?"spend_pool_#"+r.e:m
r=a.Q
if(r.length===0)return m
p=A.v(r)
o=p.i("C<1,b>")
o=new A.C(r,p.i("b(1)").a(new A.ie()),o).R(0,o.i("l(x.E)").a(new A.ig()))
o=A.bB(o,o.$ti.i("d.E"))
n=A.n(o,A.r(o).c)
B.b.al(n)
if(n.length===0)return m
return"spend_pool_"+B.b.H(n,",")},
mO(a){var s,r,q,p,o="\u0633\u064a\u062c\u0646\u0627\u0644",n="\u0627\u0633\u0628\u0631\u0627\u064a",m=A.z(a.b),l=a.c,k=A.z(l),j=m+" "+k,i=!0
if(!a.ga8()){s=a.y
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
else r=B.a.h(j,"\u0646\u0633\u0643\u0648\u064a\u0643")||B.a.h(j,"nesquik")?"nesquik_family":null}if(r!=null){q=A.lu(a,l)
if(q!=null)return r+"_size_"+A.j(q)
return r}l=k.length!==0
p=A.pB(l?k:m)
B.b.al(p)
if(p.length!==0)return B.b.H(p,"_")
return l?k:m},
nN(a){var s=a.toLowerCase()
return B.a.h(s,"\u0643\u0627\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u0627\u062f\u0628\u0648\u0631\u064a")||B.a.h(s,"cadbury")||B.a.h(s,"\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632")||B.a.h(s,"mondelez")},
ty(a){var s,r,q,p,o,n
for(s=J.F(a),r=0;s.l();){q=s.gn()
p=q.a
o=p.e
n=!0
if(o!=="by_spend")if(o!=="combo_spend")p=o!=="by_quantity"&&p.f>0
else p=n
else p=n
if(p&&q.w>r)r=q.w}return r},
nS(a,b,c,d){if(a<=0)return a
if(c){if(d>1&&a>d)return d
return a}return A.rY(a,b,d)},
rY(a,b,c){if(a<=0)return a
if(!b)return 1
if(c>0&&a>c)return c
return a},
mM(){var s=$.N.j(0,$.m2())
return s instanceof A.cJ&&s.b?s:null},
py(a,b){var s,r
if(A.mM()!=null)return a.$0()
s=new A.cJ(A.S(t.N,t.cl))
r=t.X
return A.tB(new A.fW(a,s,b),A.ap([$.m2(),s],r,r),b.i("ao<0>"))},
iP:function iP(a){this.a=a},
iQ:function iQ(a){this.a=a},
iR:function iR(a){this.a=a},
iS:function iS(a){this.a=a},
iT:function iT(){},
iU:function iU(a){this.a=a},
iV:function iV(){},
iO:function iO(a){this.a=a},
hy:function hy(){},
hz:function hz(){},
hA:function hA(a,b,c){this.a=a
this.b=b
this.c=c},
hB:function hB(){},
hC:function hC(a){this.a=a},
iN:function iN(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
iJ:function iJ(a){this.a=a},
iM:function iM(a,b){this.a=a
this.b=b},
iK:function iK(a){this.a=a},
iL:function iL(a){this.a=a},
j8:function j8(){},
j6:function j6(a){this.a=a},
j7:function j7(a,b,c){this.a=a
this.b=b
this.c=c},
j5:function j5(a,b){this.a=a
this.b=b},
iF:function iF(a,b){this.a=a
this.b=b},
j0:function j0(a,b,c){this.a=a
this.b=b
this.c=c},
iW:function iW(){},
iA:function iA(a){this.a=a},
iB:function iB(a){this.a=a},
iC:function iC(a){this.a=a},
j9:function j9(){},
ja:function ja(a){this.a=a},
im:function im(){},
io:function io(a){this.a=a},
ij:function ij(){},
ik:function ik(){},
il:function il(a){this.a=a},
ho:function ho(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
hp:function hp(){},
hq:function hq(){},
hr:function hr(){},
hs:function hs(){},
ht:function ht(){},
hu:function hu(a){this.a=a},
hv:function hv(a){this.a=a},
hw:function hw(){},
hx:function hx(a){this.a=a},
hl:function hl(){},
hm:function hm(){},
hn:function hn(){},
hi:function hi(){},
hj:function hj(){},
hk:function hk(){},
iD:function iD(a){this.a=a},
iE:function iE(a){this.a=a},
hc:function hc(){},
hd:function hd(){},
he:function he(a){this.a=a},
iG:function iG(a){this.a=a},
iH:function iH(a){this.a=a},
iI:function iI(a){this.a=a},
ip:function ip(){},
iq:function iq(a){this.a=a},
ir:function ir(a,b){this.a=a
this.b=b},
is:function is(a,b,c){this.a=a
this.b=b
this.c=c},
iv:function iv(a){this.a=a},
iw:function iw(a,b,c){this.a=a
this.b=b
this.c=c},
ix:function ix(a,b,c){this.a=a
this.b=b
this.c=c},
iu:function iu(a,b){this.a=a
this.b=b},
it:function it(a){this.a=a},
j2:function j2(a){this.a=a},
j3:function j3(a,b){this.a=a
this.b=b},
j1:function j1(a){this.a=a},
ih:function ih(){},
ii:function ii(a){this.a=a},
iX:function iX(){},
iZ:function iZ(a){this.a=a},
j_:function j_(a){this.a=a},
iY:function iY(){},
i9:function i9(){},
hE:function hE(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
hF:function hF(a){this.a=a},
hG:function hG(a){this.a=a},
hN:function hN(a,b,c){this.a=a
this.b=b
this.c=c},
hO:function hO(a){this.a=a},
hP:function hP(a){this.a=a},
hQ:function hQ(a,b){this.a=a
this.b=b},
hR:function hR(){},
hS:function hS(){},
hT:function hT(){},
hU:function hU(){},
hH:function hH(a){this.a=a},
hI:function hI(a){this.a=a},
hJ:function hJ(a,b){this.a=a
this.b=b},
hK:function hK(){},
hL:function hL(){},
hM:function hM(a,b,c){this.a=a
this.b=b
this.c=c},
hD:function hD(a,b){this.a=a
this.b=b},
ib:function ib(){},
ic:function ic(){},
hW:function hW(){},
hX:function hX(){},
hY:function hY(){},
i1:function i1(){},
i2:function i2(){},
i3:function i3(){},
i4:function i4(){},
i5:function i5(){},
i6:function i6(){},
i7:function i7(){},
i8:function i8(){},
hZ:function hZ(){},
i_:function i_(){},
i0:function i0(){},
hg:function hg(){},
j4:function j4(){},
iy:function iy(){},
ie:function ie(){},
ig:function ig(){},
I:function I(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.r=f
_.w=g},
cJ:function cJ(a){var _=this
_.a=a
_.b=!0
_.d=_.c=0},
fW:function fW(a,b,c){this.a=a
this.b=b
this.c=c},
fV:function fV(){},
bP:function bP(a,b){this.a=a
this.b=b},
q2(a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4="{MIN_SPEND}",a5=b4===B.c.aE(b4)?""+B.c.C(b4):A.j(b4),a6=A.mW(c0,b6)
if(b1>1){s=""+b1
r=!a7?"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u0645\u062a\u0639\u062f\u062f\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 (Strict Single Long Receipt Stitching & Anti-Merging Policy - AIR-61):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0645\u0639\u064a\u0627\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u062d\u0635\u0631\u0627\u064b]: \u064a\u064f\u0633\u0645\u062d \u0628\u062a\u0639\u062f\u062f \u0627\u0644\u0635\u0648\u0631 \u062d\u0635\u0631\u0627\u064b \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0645\u062b\u0644 \u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629 (Single Continuous Receipt) \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644 \u0646\u0638\u0631\u0627\u064b \u0644\u0637\u0648\u0644\u0647\u0627 (\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u0648\u0644 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u062a\u0631\u0648\u064a\u0633\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u062a\u0627\u0644\u064a \u0644\u0628\u0627\u0642\u064a \u0627\u0644\u0623\u0635\u0646\u0627\u0641\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u062e\u064a\u0631 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0646\u0647\u0627\u0626\u064a \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f).\n  * [\u0645\u0637\u0627\u0628\u0642\u0629 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629]: \u064a\u062c\u0628 \u0623\u0646 \u062a\u062a\u0637\u0627\u0628\u0642 \u0641\u064a \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0646\u0641\u0633 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0646\u0641\u0633 \u0627\u0644\u0641\u0631\u0639\u060c \u0646\u0641\u0633 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0640 POS\u060c \u0646\u0641\u0633 \u0627\u0644\u062a\u0627\u0631\u064a\u062e \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a\u060c \u0646\u0641\u0633 \u0646\u0648\u0639 \u0648\u0631\u0642 \u0627\u0644\u0643\u0627\u0634\u064a\u0631).\n  * [\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication)]: \u0639\u0646\u062f \u0627\u0644\u062a\u0642\u0627\u0637 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629\u060c \u0642\u062f \u064a\u0638\u0647\u0631 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u062e\u064a\u0631 \u0645\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u0623\u0648\u0644\u0649 \u0641\u064a \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u062b\u0627\u0646\u064a\u0629 \u0646\u062a\u064a\u062c\u0629 \u062a\u062f\u0627\u062e\u0644 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u061b \u064a\u062c\u0628 \u062d\u062a\u0645\u0627\u064b \u0639\u062f \u0627\u0644\u0635\u0646\u0641 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 \u0648\u0639\u062f\u0645 \u062a\u0643\u0631\u0627\u0631 \u0643\u0645\u064a\u062a\u0647 \u0623\u0648 \u0642\u064a\u0645\u062a\u0647 \u0645\u0637\u0644\u0642\u0627\u064b.\n  * [\u062d\u0638\u0631 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 (Zero Tolerance for Multi-Receipt Splicing)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0641\u0648\u0627\u062a\u064a\u0631 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0628\u0623\u0631\u0642\u0627\u0645 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0631\u0648\u064a\u0633\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629\u060c \u0641\u0647\u0630\u0647 \u0645\u062e\u0627\u0644\u0641\u0629 \u062c\u0633\u064a\u0645\u0629 \u0648\u062a\u0632\u0648\u064a\u0631\u061b \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b:\n    isValid = false\n    status = "rejected"\n    \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n    \u0648\u0644\u0627 \u062a\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0628\u0631\u0627\u0628\u0637 "+" \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a\u0627\u062a \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 \u0645\u0637\u0644\u0642\u0627\u064b.\n':"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0633\u0645\u0629 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 (Multi-Part & Complementary Receipts Stitching):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0627\u0644\u0646\u0645\u0637 1: \u0623\u062c\u0632\u0627\u0621 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629]: \u062a\u0645 \u0627\u0644\u062a\u0642\u0627\u0637\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644. \u0642\u0645 \u0628\u062f\u0645\u062c \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 \u0639\u0646\u062f \u0641\u0648\u0627\u0635\u0644 \u0627\u0644\u0635\u0648\u0631 (Cross-Seam Deduplication).\n  * [\u0627\u0644\u0646\u0645\u0637 2: \u0628\u0648\u0646\u0627\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629 / \u0628\u0648\u0646 \u0645\u0643\u0645\u0644 \u0644\u0646\u0641\u0633 \u0627\u0644\u0639\u0645\u064a\u0644 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (Complementary Receipts)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0628\u0648\u0646\u0627\u062a \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u064a\u0648\u0645 (\u0623\u062d\u062f\u0647\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0644\u0632\u064a\u0627\u062f\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 \u0648\u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0639\u0631\u0636):\n    - \u0627\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0641\u064a (receiptNumber) \u0628\u0631\u0627\u0628\u0637 " + " (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926").\n    - \u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0648\u0632\u0639\u0629 \u0639\u0628\u0631 \u062c\u0645\u064a\u0639 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 ('+s+' \u0635\u0648\u0631) \u0641\u064a \u0633\u0644\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u062c\u0645\u0639\u0629 \u0645\u062a\u0643\u0627\u0645\u0644\u0629 \u0641\u064a (extractedProducts).\n    - \u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0644\u0643\u0627\u0641\u0629 \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0628\u062f\u0642\u0629\u060c \u0648\u0637\u0628\u0651\u0642 \u0639\u0644\u064a\u0647 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635.\n    - \u0627\u0644\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0627\u0644\u064a\u062f\u0648\u064a\u0629 \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0647\u064a \u0647\u0648\u0627\u0645\u0634 \u062a\u0648\u0636\u064a\u062d\u064a\u0629 \u062a\u0646\u0638\u064a\u0645\u064a\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631 \u0648\u0644\u064a\u0633\u062a \u062a\u0632\u0648\u064a\u0631\u0627\u064b.\n'}else r=""
q=a6.dc(c2)
p=b7.length
s=p!==0
o=s?p:b9
if(o>0)n=s&&p<=25?"\u0642\u0627\u0626\u0645\u0629 \u0643\u0631\u0648\u062a \u0645\u0646\u062a\u062c\u0627\u062a/\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629: "+B.b.H(b7,", ")+".":'\u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 \u0643\u0627\u0641\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0625\u062c\u0645\u0627\u0644\u064a '+o+" \u0635\u0646\u0641 \u0645\u0633\u062c\u0644 \u0628\u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c). \u0627\u0628\u062d\u062b \u0639\u0646 \u0623\u064a \u0645\u0646\u062a\u062c \u062a\u0627\u0628\u0639 \u0644\u0644\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629."
else n=""
m=A.tz(c2,a6.a)
l=A.nN(c2)?'- \ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0648\u0627\u0644\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629 \u0627\u0644\u0639\u0627\u0645\u0629 (AIR-71 - \u062e\u0627\u0635\u0629 \u0628\u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632): \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a" \u0623\u0648 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629" \u062f\u0648\u0646 \u0630\u0643\u0631 \u0635\u0631\u064a\u062d \u0644\u0645\u0627\u0631\u0643\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" \u0648\u0644\u0645 \u064a\u0643\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629\u060c \u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647 \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false. \u0623\u064a \u0633\u0637\u0631 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0647\u0627 (isTargetCompany = true).':'- \ud83d\uded1 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 / \u0627\u0644\u0628\u0627\u0646\u062f\u0644 / \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062c\u0645\u0639\u0629: \u0647\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0639\u0627\u062f\u064a\u0629. \u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c \u0643\u0644 \u0633\u0637\u0631 \u0645\u0646\u062a\u062c \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a extractedProducts \u062f\u0648\u0646 \u062d\u0630\u0641 \u0623\u0648 \u062f\u0645\u062c. \u0623\u064a \u0633\u0637\u0631 \u064a\u0643\u0648\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0623\u0648 \u0627\u0633\u0645\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a "'+c2+'" \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 (isTargetCompany = true) \u0648\u064a\u064f\u062d\u062a\u0633\u0628 \u0633\u0639\u0631\u0647 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 \u0636\u0645\u0646 targetCompanyTotal\u060c \u062d\u062a\u0649 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0633\u0645\u0647 \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a". \u0642\u0627\u0639\u062f\u0629 AIR-71 \u062e\u0627\u0635\u0629 \u0628\u062d\u0645\u0644\u0627\u062a \u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632 \u0641\u0642\u0637 \u0648\u0644\u0627 \u062a\u0646\u0637\u0628\u0642 \u0647\u0646\u0627.'
k=m.length!==0?'\ud83c\udff7\ufe0f \u062d\u0648\u0643\u0645\u0629 \u062a\u0641\u0643\u064a\u0643 \u0648\u062a\u0648\u0631\u064a\u062b \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 (Umbrella Sub-Brands Inheritance - AIR-59):\n- \u0646\u0638\u0631\u0627\u064b \u0644\u0623\u0646 \u0623\u0646\u0638\u0645\u0629 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 (POS) \u0641\u064a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u062a\u0637\u0628\u0639 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0641\u0642\u0637 \u062f\u0648\u0646 \u0627\u0633\u0645 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0642\u0627\u0628\u0636\u0629 "'+c2+'":\n- \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0648\u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0641\u064a \u0647\u0630\u0647 \u0627\u0644\u062d\u0645\u0644\u0629 \u062a\u0634\u0645\u0644 \u0635\u0631\u0627\u062d\u0629\u064b:\n  ['+B.b.H(m,"\u060c ")+"]\n- \u26a0\ufe0f \u0625\u0644\u0632\u0627\u0645 \u0642\u0637\u0639\u064a \u0644\u0646\u0645\u0648\u0630\u062c \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a: \u0623\u064a \u0635\u0646\u0641 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0623\u064a\u0627\u064b \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0627\u0644: \u0635\u0627\u0628\u0648\u0646 \u0623\u0648 \u0633\u0627\u0626\u0644 \u0623\u0648 \u0634\u0627\u0645\u0628\u0648 \u0623\u0648 \u0645\u0633\u062d\u0648\u0642 \u0623\u0648 \u0645\u0646\u0627\u062f\u064a\u0644 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0642\u0627\u0626\u0645\u0629 \u0623\u0639\u0644\u0627\u0647 \u0645\u062b\u0644: "+A.lF(m,0,A.bR(3,"count",t.S),A.v(m).c).H(0,"\u060c ")+') \u0647\u0648 \u0635\u0646\u0641 \u0634\u0631\u0639\u064a \u0648\u0623\u0635\u064a\u0644 \u0648\u0645\u0639\u062a\u0645\u062f \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0628\u0646\u0633\u0628\u0629 100% (\u0639\u064a\u0651\u0646: isTargetCompany = true)\u060c \u0648\u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c\u0647 \u0641\u0648\u0631\u0627\u064b \u0641\u064a (extractedProducts) \u0648\u062c\u0645\u0639 \u0642\u064a\u0645\u062a\u0647 \u0641\u064a (targetCompanyTotal) \u0648\u062a\u0637\u0628\u064a\u0642 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635 \u0639\u0644\u064a\u0647 \u062f\u0648\u0646 \u0623\u064a \u0627\u0633\u062a\u0628\u0639\u0627\u062f.\n':""
if(b6.length!==0){j=new A.cB(b6,A.v(b6).i("cB<1>")).gdF().ae(0,new A.jf(),t.N).H(0,"\n")
i=B.a.h(c2.toLowerCase(),"unilever")||B.a.h(c2,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631")||B.b.v(b6,new A.jg())?'1. [\u062d\u0627\u0631\u0633 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0643\u0644 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a \u0644\u0644\u0639\u0628\u0648\u0629 (Physical Packaging & Form Guard)]:\n   - **\u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 (Roll-on / Stick \u0628\u062d\u062c\u0645 50 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0631\u0648\u0644 \u0623\u0648\u0646 / \u0631\u0648\u0648\u0644 / \u0633\u062a\u064a\u0643 (\u0645\u062b\u0644 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627 \u0631\u0648\u0644 \u0627\u0648\u0646" \u0623\u0648 "\u0627\u0643\u0633 \u0631\u0648\u0644 \u0627\u0648\u0646" 50 \u0645\u0644) \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0644 \u0634\u0631\u0627\u0621 2 \u0631\u0648\u0644 \u0623\u0648\u0646 -> \u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0645\u0637\u0644\u0642\u0627\u064b \u0645\u0637\u0627\u0628\u0642\u062a\u0647 \u0645\u0639 \u0623\u064a \u0642\u0627\u0639\u062f\u0629 \u062a\u062e\u0635 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0645\u062b\u0644 \u0639\u0631\u0648\u0636 \u0627\u0644\u0640 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646) \u062d\u062a\u0649 \u0644\u0648 \u062a\u0636\u0645\u0646\u062a \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0633\u0645 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627" \u0623\u0648 "\u0623\u0643\u0633" \u0623\u0648 "\u062d\u0631\u064a\u0645\u064a" \u0623\u0648 "\u0631\u062c\u0627\u0644\u064a".\n   - **\u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (Aerosol Bodyspray \u0628\u062d\u062c\u0645 150 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0627\u0633\u0628\u0631\u0627\u064a / \u0628\u062e\u0627\u062e \u0645\u0632\u064a\u0644 \u0639\u0631\u0642 \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0639\u0631\u0648\u0636 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0623\u0648 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646/\u0627\u0644\u0634\u0631\u0646\u0643 \u0627\u0644\u0645\u0632\u062f\u0648\u062c)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0645\u0646 \u0645\u0637\u0627\u0628\u0642\u0629 \u0639\u0631\u0648\u0636 \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646.\n   - **\u0627\u0644\u0634\u0627\u0645\u0628\u0648 \u0648\u0627\u0644\u0628\u0644\u0633\u0645 (400 \u0645\u0644 \u0648 360 \u0645\u0644)**: \u0639\u0628\u0648\u0627\u062a \u062a\u0631\u064a\u0632\u064a\u0645\u064a 400 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u062a\u0631\u064a\u0632\u064a\u0645\u064a (2 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 250 \u0645\u0644). \u0639\u0628\u0648\u0627\u062a \u0643\u0644\u064a\u0631 360 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u0643\u0644\u064a\u0631 (1 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 90 \u0645\u0644).\n   - **\u0645\u0639\u062c\u0648\u0646 \u0627\u0644\u0623\u0633\u0646\u0627\u0646 \u0648\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0628\u0639\u062f\u0629**: \u0623\u064a \u0645\u0646\u062a\u062c \u0645\u0639\u062c\u0648\u0646 \u0623\u0633\u0646\u0627\u0646 (\u0645\u062b\u0644 \u0633\u0646\u0633\u0648\u062f\u0627\u064a\u0646 \u0623\u0648 \u0633\u064a\u062c\u0646\u0627\u0644 \u063a\u064a\u0631 \u0645\u0634\u0631\u0648\u0637) \u0623\u0648 \u0645\u0646\u0638\u0641\u0627\u062a (\u0645\u062b\u0644 \u0643\u0644\u0648\u0631\u0643\u0633) \u064a\u064f\u0633\u062a\u0628\u0639\u062f \u0643\u0644\u064a\u0627\u064b \u0648\u0644\u0627 \u064a\u064f\u0645\u0646\u062d \u0623\u064a \u0647\u062f\u0627\u064a\u0627.\n   - **\u062d\u0632\u0645 \u0627\u0644\u0628\u0646\u062f\u0644 \u0627\u0644\u0645\u0632\u062f\u0648\u062c\u0629 \u0648\u0627\u0644\u0634\u0631\u0646\u0643 (Twin Bundles)**: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0635\u0646\u0641 \u062d\u0632\u0645\u0629 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0634\u0631\u0646\u0643 (\u0645\u062b\u0644 \u0639\u0628\u0648\u0629 \u0623\u0643\u0633 2 \u0642\u0637\u0639\u0629 \u0623\u0648 \u0633\u0639\u0631 335 \u062c.\u0645 \u0628\u0635\u0627\u0641\u064a 270 \u062c.\u0645\u060c \u0623\u0648 \u0631\u064a\u0643\u0633\u0648\u0646\u0627 150 \u0645\u0644 275 \u062c.\u0645\u060c \u0623\u0648 \u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 400 \u0645\u0644 \u0643\u0648\u062f 6221155612182\u060c \u0623\u0648 \u0635\u0627\u0646\u0633\u064a\u0644\u0643 \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 350 \u0645\u0644 \u0643\u0648\u062f 6221155611154 \u0628\u0633\u0639\u0631 184 \u062c.\u0645\u060c \u0623\u0648 \u0623\u064a \u0635\u0646\u0641 \u064a\u062a\u0636\u0645\u0646 \u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645 \u0645\u0639\u0627\u064b \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631)\u060c \u064a\u064f\u0639\u0627\u0645\u0644 \u0627\u0644\u0635\u0646\u0641 \u0643\u0640 (2 \u0642\u0637\u0639\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629) \u0648\u064a\u0637\u0627\u0628\u0642 \u0641\u0648\u0631\u0627\u064b \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0640 2 \u0642\u0637\u0639\u0629 \u0648\u062a\u0645\u0646\u062d \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0642\u0631\u0631\u0629 \u0645\u0628\u0627\u0634\u0631\u0629 \u062d\u062a\u0649 \u0644\u0648 \u0637\u064f\u0628\u0639\u062a \u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0641\u064a \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n   - **\u062d\u0638\u0631 \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (Single Large Bottle Invariant - AIR-63)**: \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (\u0628\u062d\u062c\u0645 600 \u0645\u0644\u060c 700 \u0645\u0644\u060c 900 \u0645\u0644\u060c 1 \u0644\u062a\u0631\u060c \u0645\u062b\u0644 "\u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648 600\u0645\u0644" \u0623\u0648 "\u0643\u0644\u064a\u0631 600\u0645\u0644" \u0623\u0648 "\u0635\u0627\u0646\u0633\u064a\u0644\u0643 700\u0645\u0644") \u0647\u064a \u0639\u0628\u0648\u0627\u062a \u0641\u0631\u062f\u064a\u0629 \u0639\u0627\u062f\u064a\u0629 \u062a\u0628\u0627\u0639 \u0628\u0633\u0639\u0631 \u0645\u0631\u062a\u0641\u0639 \u0628\u0637\u0628\u064a\u0639\u062a\u0647\u0627 (200-350 \u062c.\u0645 \u0644\u0644\u0639\u0628\u0648\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0645\u0639\u0627\u0645\u0644\u062a\u0647\u0627 \u0643\u062d\u0632\u0645 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u062a\u0647\u0627 (quantity) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0633\u0639\u0631\u0647\u0627 \u0627\u0644\u0645\u0631\u062a\u0641\u0639 \u0637\u0627\u0644\u0645\u0627 \u0644\u0645 \u064a\u0630\u0643\u0631 \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0635\u0631\u0627\u062d\u0629 \u0623\u0646\u0647 \u0639\u0631\u0636 \u0645\u0632\u062f\u0648\u062c (\u0645\u062b\u0644 "\u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645" \u0623\u0648 "\u0639\u0631\u0636 2\u0642" \u0623\u0648 "\u0628\u0627\u0646\u062f\u0644"). \u0634\u0631\u0627\u0621 1 \u0639\u0628\u0648\u0629 600 \u0645\u0644 = 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637 \u0648\u062a\u0645\u0646\u062d \u0641\u0631\u0635\u0629/\u0647\u062f\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637.\n':'1. [\u062d\u0648\u0643\u0645\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0633\u0644\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062a\u0627\u0645]:\n   - \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" (\u0633\u0648\u0627\u0621 \u0623\u0644\u0628\u0627\u0646\u060c \u0632\u0628\u0627\u062f\u064a\u060c \u062d\u0644\u064a\u0628\u060c \u0623\u062c\u0628\u0627\u0646\u060c \u0639\u0635\u0627\u0626\u0631\u060c \u0628\u0642\u0648\u0644\u064a\u0627\u062a\u060c \u0625\u0644\u062e) \u0648\u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u062a\u064f\u062f\u0631\u062c \u0641\u064a (extractedProducts) \u0648\u062a\u062d\u0633\u0628 \u0641\u064a (targetCompanyTotal).\n   - \u0641\u064a \u0639\u0631\u0648\u0636 \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a (by_spend): \u064a\u064f\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0635\u0627\u0641\u064a \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0644\u0645\u0642\u0627\u0631\u0646\u062a\u0647 \u0628\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628.\n'
h="- \u0645\u062d\u0631\u0643 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0648\u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Promotional Rules Engine):\n"+j+"\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a (Strict Dynamic Rules & Tenant Isolation):\n"+i+'\n2. \u0627\u0641\u062d\u0635 \u0628\u062f\u0642\u0629 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0639 \u0645\u0631\u0627\u0639\u0627\u0629 \u0643\u0627\u0641\u0629 \u0627\u0644\u0627\u062e\u062a\u0644\u0627\u0641\u0627\u062a \u0627\u0644\u0625\u0645\u0644\u0627\u0626\u064a\u0629 \u0648\u0627\u0644\u0637\u0628\u0627\u0639\u064a\u0629 \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n3. [\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062a\u0632\u0627\u0645\u0646\u0629 (Multi-Offer Bundling)]: \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0623\u0635\u0646\u0627\u0641\u0627\u064b \u062a\u062d\u0642\u0642 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a \u0645\u062e\u062a\u0644\u0641 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0642\u0645 \u0628\u062a\u0636\u0645\u064a\u0646 \u0643\u0627\u0641\u0629 \u0645\u0639\u0631\u0641\u0627\u062a \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0641\u064a \u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0644: ["rule_3", "rule_5"])\u060c \u0648\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0643\u0627\u0641\u0622\u062a \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629 \u0641\u064a (matchedRewardAmount)\u060c \u0648\u0643\u062a\u0627\u0628\u0629 \u0645\u0644\u062e\u0635 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0641\u064a (matchedRewardValue).\n4. [\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 \u0623\u0648\u0644\u0627\u064b]: \u0625\u0630\u0627 \u0627\u0646\u0637\u0628\u0642\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0623\u0648 \u0646\u0641\u0633 \u0645\u0628\u0644\u063a \u0627\u0644\u0625\u0646\u0641\u0627\u0642\u060c \u0627\u0628\u062f\u0623 \u0628\u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0630\u0627\u062a \u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 (\u0627\u0644\u0641\u0648\u0627\u062a\u0634\u0631 \u0628\u0642\u064a\u0645\u062a\u0647 \u0627\u0644\u0646\u0642\u062f\u064a\u0629\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0639\u064a\u0646\u064a\u0629 \u0628\u0642\u064a\u0645\u062a\u0647\u0627 \u0641\u064a \u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0628\u062f\u0648\u0646 \u0642\u064a\u0645\u0629 \u062a\u0623\u062a\u064a \u0628\u0639\u062f\u0647\u0627 \u0645\u0631\u062a\u0628\u0629 \u0628\u0627\u0644\u0645\u0633\u062a\u0648\u0649 \u0627\u0644\u0623\u0639\u0644\u0649). \u0627\u0645\u0646\u062d\u0647\u0627 \u062b\u0645 \u0627\u062e\u0635\u0645 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0630\u064a \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647\u060c \u0648\u0644\u0627 \u062a\u064f\u0645\u0646\u062d \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0623\u0642\u0644 \u0625\u0644\u0627 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0645\u062a\u0628\u0642\u064a \u0641\u0642\u0637. \u0644\u0627 \u062a\u062c\u0645\u0639 \u0623\u0628\u062f\u0627\u064b \u0647\u062f\u064a\u0629 \u0623\u0642\u0644 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0628\u0644\u063a (\u0645\u062b\u0627\u0644: 627 \u062c.\u0645 \u0645\u0639 \u0642\u0648\u0627\u0639\u062f 450 \u0648350 \u0648150 = \u0641\u0648\u0627\u062a\u0634\u0631 \u0642\u0627\u0639\u062f\u0629 450 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 + \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0627\u0642\u064a 177\u060c \u0648\u0644\u064a\u0633 4 \xd7 \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150).\n5. [\u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u062a\u062a\u064a\u062d \u0627\u0644\u0645\u0636\u0627\u0639\u0641\u0629\u060c \u0627\u062d\u0633\u0628 \u0639\u062f\u062f \u0645\u0631\u0627\u062a \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0639\u0631\u0636 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0623\u0648 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062a\u0627\u062d\u0629 \u0644\u0647\u0627 \u0641\u0642\u0637 (\u0628\u0639\u062f \u062e\u0635\u0645 \u0645\u0627 \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629) \u0648\u0627\u0636\u0631\u0628 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629 \u0628\u0639\u062f\u062f \u0627\u0644\u0645\u0631\u0627\u062a.\n6. \u0642\u0645 \u0628\u062a\u0639\u0628\u0626\u0629 \u062d\u0642\u0644 (matchedRuleId) \u0628\u0645\u0639\u0631\u0641 \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0623\u0648\u0644\u0649\u060c \u0648(matchedRuleTitle) \u0628\u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0642\u0627\u0639\u062f\u0629\u060c \u0648(matchedRewardType) \u0628\u0646\u0648\u0639 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629.\n7. [\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0633\u062a\u0647\u0644\u0627\u0643 \u0627\u0644\u0643\u0645\u064a\u0627\u062a]: \u0643\u0644 \u0635\u0646\u0641 \u064a\u0637\u0627\u0628\u0642 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0627\u0645\u062a\u0647 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0641\u0642\u0637\u060c \u0648\u062a\u064f\u062e\u0635\u0645 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0633\u062a\u0647\u0644\u0643\u0629 \u0641\u0648\u0631\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0629 \u0644\u0645\u0646\u0639 \u0627\u062d\u062a\u0633\u0627\u0628 \u0646\u0641\u0633 \u0627\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636.\n8. \u0625\u0630\u0627 \u0644\u0645 \u062a\u0646\u0637\u0628\u0642 \u0623\u064a \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f\u060c \u0627\u062a\u0631\u0643 \u062d\u0642\u0644 (matchedRuleId) \u0641\u0627\u0631\u063a\u0627\u064b "" \u0648\u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 \u0641\u0627\u0631\u063a\u0629 [].\n'}else h=""
if(b8.length!==0){s=A.v(b8)
g="- \u062f\u0644\u064a\u0644 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0627\u0644\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0647\u064a\u0643\u0644\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 (Store Branches & POS Signatures):\n"+new A.C(b8,s.i("b(1)").a(new A.jh()),s.i("C<1,b>")).H(0,"\n")+'\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0648\u0642\u0648\u0627\u0639\u062f \u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f (Mandatory Branch Matching Rules):\n1. [\u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0644\u0642\u0629 \u0631\u0642\u0645 1]: \u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0648\u0631\u0642\u0645 \u0627\u0644\u0640 POS \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "Store: 224" \u0623\u0648 "Store: 243" \u0623\u0648 "POS: 224" \u0623\u0648 \u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 \u0636\u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u0639\u0627\u0645\u0644\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0645\u062b\u0644 "93/3/224/...") \u0645\u0639 \u062f\u0644\u064a\u0644 \u0623\u0643\u0648\u0627\u062f \u0648\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n2. [\u062a\u062c\u0627\u0647\u0644 \u0646\u0635\u0648\u0635 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0648\u0627\u0644\u0627\u0641\u062a\u062a\u0627\u062d\u0627\u062a \u0641\u064a \u0627\u0644\u062a\u0630\u064a\u064a\u0644]: \u0644\u0627 \u062a\u0633\u062a\u062e\u062f\u0645 \u0623\u0628\u062f\u0627\u064b \u0627\u0644\u0639\u0628\u0627\u0631\u0627\u062a \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 \u0623\u0633\u0641\u0644\u0647\u0627 (\u0645\u062b\u0644: "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 \u0645\u062f\u064a\u0646\u0629 \u0628\u062f\u0631" \u0623\u0648 "\u0632\u0648\u0631\u0648\u0627 \u0641\u0631\u0639\u0646\u0627 \u0627\u0644\u062c\u062f\u064a\u062f") \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0641\u0631\u0639\u061b \u0641\u0647\u0630\u0647 \u0625\u0639\u0644\u0627\u0646\u0627\u062a \u062a\u0633\u0648\u064a\u0642\u064a\u0629 \u0639\u0627\u0645\u0629 \u0644\u062c\u0645\u064a\u0639 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0644\u064a\u0633\u062a \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0630\u064a \u0623\u0635\u062f\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629. \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0627\u0644\u0645\u0635\u062f\u0631 \u0647\u0648 \u0627\u0644\u0645\u0643\u062a\u0648\u0628 \u0641\u064a \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 (Store Code / POS).\n3. [\u0627\u0644\u0646\u062a\u064a\u062c\u0629]: \u0625\u0630\u0627 \u062a\u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639 \u0623\u064a \u0641\u0631\u0639 \u0645\u0646 \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0641\u064a \u0627\u0644\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0627\u0644: Store 224 \u064a\u0637\u0627\u0628\u0642 \u0641\u0631\u0639 \u0639\u062c\u0645\u064a \u0633\u062a\u0627\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f)\u060c \u0641\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 (isBranchMatched = true) \u0648\u062a\u0639\u064a\u064a\u0646 (branchDetected = \u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0644\u0643\u0648\u062f).\n'}else g=""
if(B.a.k(c1).length!==0){s=B.a.a5(c1,A.e("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
f=A.v(s)
e=f.i("C<1,b>")
e=new A.C(s,f.i("b(1)").a(new A.ji()),e).R(0,e.i("l(x.E)").a(new A.jj()))
d=A.n(e,e.$ti.i("d.E"))
c=d.length>1?"\u062a\u0634\u0645\u0644 \u0623\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0622\u062a\u064a\u0629: ["+B.b.H(d," \u0623\u0648 ")+"] (\u0623\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u064a \u0633\u0644\u0633\u0644\u0629 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0645\u0639\u062a\u0645\u062f\u0629 \u0648\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647\u0627 \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629)":'"'+c1+'"'
s=!b2&&a9.length!==0
f="- \u0627\u0644\u0633\u0644\u0633\u0644\u0629/\u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0644\u062d\u0645\u0644\u0629: "+c
b=s?f+".\n- \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u062d\u0635\u0631\u0627\u064b \u0644\u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636: ["+B.b.H(a9,"\u060c ")+"].\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u0633\u0644\u0633\u0644\u0629: \u0627\u0641\u062d\u0635 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 (Store ID / POS) \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646\u0647 \u0623\u0648 \u0631\u0642\u0645\u0647 \u0641\u064a (branchDetected). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u062d\u062f \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 \u0623\u0648 \u062a\u062d\u0645\u0644 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0644\u0641\u0631\u0639 \u0645\u0639\u062a\u0645\u062f\u060c \u062d\u062f\u062f (isBranchMatched = true). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 ("+B.b.H(d," \u0623\u0648 ")+"), \u0641\u0644\u0627 \u062a\u0639\u062a\u0628\u0631\u0647\u0627 \u0623\u0628\u062f\u0627\u064b \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0644 \u062d\u062f\u062f (isBranchMatched = true) \u0637\u0627\u0644\u0645\u0627 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639\u062a\u0645\u062f.\n"+g+"\n":f+" (\u0643\u0627\u0641\u0629 \u0627\u0644\u0641\u0631\u0648\u0639 \u0645\u0634\u0645\u0648\u0644\u0629).\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639: \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected)\u060c \u0648\u062d\u062f\u062f (isBranchMatched = true) \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.\n"+g+"\n"}else b=g.length!==0?g:""
b+='\n- \u0645\u0635\u062f\u0631 \u0627\u0644\u0641\u0631\u0639 (branchDetected): \u062e\u0630 \u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 (\u0636\u0645\u0646 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Store/POS) \u0623\u0648 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u0642\u0637\u060c \u0648\u0644\u0627 \u062a\u0623\u062e\u0630\u0647 \u0623\u0628\u062f\u0627\u064b \u0645\u0646 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0623\u0648 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 ...").\n'
if(a8){a=b3>0?" \u0628\u062d\u062f \u0623\u0642\u0635\u0649 "+b3+" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629":""
if(b5==="quantity")a0="- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0637\u0631\u062f\u064a\u0627\u064b \u0645\u0639 \u062a\u0643\u0631\u0627\u0631 \u0648\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0646\u062a\u062c \u0627\u0644\u0645\u0634\u0631\u0648\u0637 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0627\u0644: \u0634\u0631\u0627\u0621 1 \u0642\u0637\u0639\u0629 = 1 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u0629\u060c \u0634\u0631\u0627\u0621 2 \u0642\u0637\u0639\u0629 = 2 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u062a\u0627\u0646\u060c \u0634\u0631\u0627\u0621 3 \u0642\u0637\u0639 = 3 \u0647\u062f\u0627\u064a\u0627/\u0641\u0631\u0635)"+a+".\n"
else a0=b5==="spend"?"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0648\u0627\u0644\u0644\u0639\u0628 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0628\u0644\u063a: \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0647\u0648 "+a5+" \u062c.\u0645. \u0643\u0644 \u0645\u0636\u0627\u0639\u0641 \u0644\u0647\u0630\u0627 \u0627\u0644\u0645\u0628\u0644\u063a \u0645\u0646 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u064a\u0645\u0646\u062d \u0627\u0644\u0639\u0645\u064a\u0644 \u0641\u0631\u0635\u0629 \u0625\u0636\u0627\u0641\u064a\u0629"+a+".\n":"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0641\u0648\u0631\u064a\u0629 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062a\u0636\u0627\u0639\u0641 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0642\u064a\u0645\u0629 \u0627\u0644\u0634\u0631\u0627\u0621 ("+a5+" \u062c.\u0645)"+a+".\n"}else a0=""
a1=a7?'- [\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628]: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0639\u0644\u0649 \u0628\u0648\u0646\u064a\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u064a\u0646 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0648\u0627\u0644\u064a\u0648\u0645 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (\u0623\u062d\u062f\u0647\u0645\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 \u0645\u062f\u0648\u0646 \u0639\u0644\u064a\u0647 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629"): \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645\u064a \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0645\u062f\u0645\u062c\u064a\u0646 \u0628\u0641\u0627\u0635\u0644 " + " \u0641\u064a (receiptNumber) (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926")\u060c \u0648\u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0645\u0646 \u0643\u0644\u0627 \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0641\u064a (extractedProducts)\u060c \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0645\u062c\u0645\u0648\u0639 \u0642\u064a\u0645\u062a\u0647\u0645\u0627 \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0641\u064a (targetCompanyTotal) (\u0645\u062b\u0627\u0644: 751.00 + 55.00 = 806.00 \u062c.\u0645)\u060c \u0648\u0637\u0628\u0651\u0642 \u0627\u0644\u0639\u0631\u0636 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0639\u0644\u0649 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a.':'- [\u0645\u0639\u064a\u0627\u0631 \u0646\u0632\u0627\u0647\u0629 \u0648\u0627\u0633\u062a\u0642\u0644\u0627\u0644\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 - AIR-61]:\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u062f\u0645\u062c \u0623\u0648 \u062c\u0645\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0646\u0641\u0635\u0644 (\u0633\u0648\u0627\u0621 \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0645\u0627 \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u0623\u0648 \u062a\u0645 \u0631\u0641\u0639\u0647\u0645\u0627 \u0643\u0623\u062c\u0632\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629) \u0644\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0642\u064a\u0645\u0629 \u0623\u0648 \u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0625\u0646\u0641\u0627\u0642.\n  * \u0643\u0644 \u0645\u0637\u0627\u0644\u0628\u0629 \u0623\u0648 \u0645\u0639\u0627\u0645\u0644\u0629 \u064a\u062c\u0628 \u0623\u0646 \u062a\u0633\u062a\u0646\u062f \u0625\u0644\u0649 [\u0641\u0627\u062a\u0648\u0631\u0629 \u0643\u0627\u0634\u064a\u0631 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0628\u0630\u0627\u062a\u0647\u0627] \u0628\u0631\u0623\u0633 \u0648\u0627\u062d\u062f\u0629 \u0648\u0631\u0642\u0645 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f \u0648\u062a\u0627\u0631\u064a\u062e \u0648\u062a\u0648\u0642\u064a\u062a \u0648\u0627\u062d\u062f \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0648\u0627\u062d\u062f.\n  * \u0625\u0630\u0627 \u0638\u0647\u0631 \u0641\u064a \u0627\u0644\u0635\u0648\u0631\u0629 \u0623\u0648 \u0627\u0644\u0645\u0631\u0641\u0642\u0627\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0628\u0623\u0631\u0642\u0627\u0645 \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629: \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b isValid = false\u060c \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0642\u064a\u0645\u0647\u0645\u0627\u060c \u0648\u0644\u0627 \u062a\u0636\u0639 \u0641\u0627\u0635\u0644 "+" \u0641\u064a \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n  * \u0627\u0644\u0627\u0633\u062a\u062b\u0646\u0627\u0621 \u0627\u0644\u0648\u062d\u064a\u062f \u0644\u0644\u0635\u0648\u0631 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0647\u0648: \u0627\u0644\u062a\u0642\u0627\u0637 [\u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629] \u0627\u0644\u062a\u064a \u0644\u0627 \u064a\u062a\u0633\u0639 \u0644\u0647\u0627 \u0643\u0627\u062f\u0631 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u060c \u0645\u0639 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u062a\u0627\u0645 \u0644\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication).'
if(B.a.k(b0).length!==0){s=A.p(b0,"{TARGET_COMPANY}",c2)
f=B.b.H(a6.dS(c0),", ")
s=A.p(s,"{REQUIRED_PRODUCTS}",f)
s=A.p(s,"{RETAIL_CHAIN}",c1)
f=B.b.H(a9,", ")
a2=A.p(s,"{BRANCHES}",f)
if(b4>0)a2=A.p(a2,a4,a5)
else{s=A.e("\\n?-?\\s*\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u064a\u062c\u0628 \u0623\u0646 \u064a\u0644\u0628\u064a \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649\\s*\\{MIN_SPEND\\}[^\\n]*",!0,!1)
s=A.p(a2,s,"")
a2=A.p(s,a4,"0")}a3=a2+("\n\u062a\u0646\u0628\u064a\u0647\u0627\u062a \u0625\u0636\u0627\u0641\u064a\u0629 \u0647\u0627\u0645\u0629 \u062c\u062f\u0627\u064b:\n1. \u0627\u0628\u062d\u062b \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 (Date / \u0627\u0644\u062a\u0627\u0631\u064a\u062e) \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647 \u0628\u0648\u0636\u0648\u062d \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n2. \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Transaction ID \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0639\u0645\u0644\u064a\u0629 \u0641\u064a \u062d\u0642\u0644 receiptNumber (\u0645\u062b\u0627\u0644: TP0001000420897 \u0623\u0648 07611-019260005484 \u0623\u0648 120001000420897). \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647. \u0625\u064a\u0627\u0643 \u0648\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 \u0627\u0644\u0628\u0637\u0627\u0642\u0629 \u0627\u0644\u0636\u0631\u064a\u0628\u064a\u0629 (\u0628.\u0636 / Tax ID) \u0623\u0648 \u0627\u0644\u0633\u062c\u0644 \u0627\u0644\u062a\u062c\u0627\u0631\u064a (\u0633.\u062a / CR) \u0643\u0631\u0642\u0645 \u0644\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n3. \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u062f\u0642\u0629.\n"+b+"\n"+n+"\n"+q+"\n"+h+"\n"+a0+r+"\n\n"+k+'\n\ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n- \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n- \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n- \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n  * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n'+l+'\n- \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n\ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n- \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n- \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n\n\ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n- [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n- [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n'+a1+'\n- [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n- [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n- [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n- \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n- [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n  * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n  * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n  * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n- \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628 \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645\u060c \u0648\u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645\u060c \u0648\u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645\u060c \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n- \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n\n\u062a\u0623\u0643\u062f \u0645\u0646 \u0625\u0631\u062c\u0627\u0639 \u0627\u0644\u0646\u062a\u064a\u062c\u0629 \u0628\u0635\u064a\u063a\u0629 JSON \u0627\u0644\u0645\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0627\u0644\u062d\u0642\u0648\u0644 \u0627\u0644\u0645\u0641\u0631\u0648\u0636\u0629:\nisValid (boolean), receiptNumber (string), targetCompanyTotal (number), receiptDate (string), receiptTime (string), storeChainDetected (string), branchDetected (string), isBranchMatched (boolean), isHandwritten (boolean), isThermalPosReceipt (boolean), isTampered (boolean), isScreenCapture (boolean), chancesEarned (integer), message (string).\n')}else a3='        \u0623\u0646\u062a \u0645\u0633\u0627\u0639\u062f \u0630\u0643\u064a \u0648\u0645\u062f\u0642\u0642 \u0645\u0627\u0644\u064a \u0648\u0623\u0645\u0646\u064a \u0641\u0627\u0626\u0642 \u0627\u0644\u062f\u0642\u0629 \u0645\u062a\u062e\u0635\u0635 \u0641\u064a \u0641\u062d\u0635 \u0648\u062a\u062f\u0642\u064a\u0642 \u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a \u0648\u0643\u0634\u0641 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0644\u0639\u0631\u0648\u0636 "'+c2+'".\n        \u0642\u0645 \u0628\u062a\u062d\u0644\u064a\u0644 \u0635\u0648\u0631\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0645\u0631\u0641\u0642\u0629 \u0641\u0648\u0631\u064a\u0627\u064b \u0648\u0628\u0623\u0642\u0635\u0649 \u0633\u0631\u0639\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u062a\u0627\u0644\u064a\u0629:\n        \n        1. "\u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639": \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0633\u0644\u0633\u0644\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0641\u064a (storeChainDetected)\u060c \u0648\u0627\u0633\u0645 \u0623\u0648 \u0631\u0642\u0645 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected).\n        '+b+'\n        2. "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" (Receipt Number \u0623\u0648 Transaction ID). \u0642\u062f \u064a\u0643\u0648\u0646 \u0631\u0642\u0645 \u0627\u0644\u0628\u0648\u0646 \u0623\u0648 \u0627\u0644\u062a\u0631\u0643\u064a\u0628\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u0627\u0644\u0623\u0639\u0644\u0649 \u0623\u0648 \u0627\u0644\u0623\u0633\u0641\u0644 (\u0645\u062b\u0627\u0644: 295/8/211/220726)\u060c \u0627\u0628\u062d\u062b \u0639\u0646\u0647 \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647. \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647.\n        3. "\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621" (Receipt Date). \u0627\u0633\u062a\u062e\u0631\u062c \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u064a\u0648\u0645 \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n        4. '+n+"\n        5. "+q+"\n        6. "+h+"\n        7. \u0627\u062d\u0633\u0628 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0624\u0647\u0644 \u0644\u0644\u062d\u0645\u0644\u0629 \u0641\u064a \u062d\u0642\u0644 (targetCompanyTotal).\n        8. "+a0+r+"\n        \n        "+k+'\n        \ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n        - \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n        - \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n        - \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n          * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n          * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n        - \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n        \ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n        - \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n        - \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n        \n        \ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n        - [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n        - [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n        '+a1+'\n        - [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n        - [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n        - [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n        \n        \u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n        - [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n          * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n          * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n          * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n        - \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628:\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 198).\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645 \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 230).\n          * \u0648\u0636\u0639 \u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 32).\n          * \u0648\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u062f\u0641\u0648\u0639 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n        - \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n        \n        \u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u0648\u0627\u0641\u0642\u0629 (isValid = true):\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0623\u0635\u0644\u064a \u0648\u062d\u0642\u064a\u0642\u064a \u0648\u0645\u0642\u0631\u0648\u0621 \u0648\u063a\u064a\u0631 \u0645\u0643\u062a\u0648\u0628 \u0628\u0627\u0644\u064a\u062f (isThermalPosReceipt = true \u0648 isHandwritten = false).\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0648\u0627\u0636\u062d\u0627\u064b \u0648\u0645\u0648\u062c\u0648\u062f\u0627\u064b.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0633\u0627\u0631\u064a\u0629 \u0648\u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u062a\u0627\u0631\u064a\u062e \u0634\u0631\u0627\u0621 \u0648\u0627\u0636\u062d.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0634\u062a\u0645\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0645\u0624\u0647\u0644\u0629 \u0644\u0644\u0639\u0631\u0636 \u0645\u0646 "'+c2+'" \u0648\u0641\u0642 \u0627\u0644\u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u062d\u062f\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u064a\u0646 \u0644\u0644\u0639\u0631\u0636 (isBranchMatched = true).\n        \n        \u0641\u064a \u062d\u0642\u0644 \u0627\u0644\u0640 (message)\u060c \u0642\u0645 \u0628\u0643\u062a\u0627\u0628\u0629 \u062a\u0642\u0631\u064a\u0631 \u0628\u0627\u0644\u0644\u063a\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0645\u0648\u062c\u0632 \u0648\u062f\u0642\u064a\u0642 \u0628\u0646\u062a\u064a\u062c\u0629 \u0627\u0644\u0641\u062d\u0635.\n      '
a3=B.a.h(a3,"TAG-84")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 (POS Name/Numbers Line Pairing - TAG-84):\n- \u0628\u0639\u0636 \u0627\u0644\u0628\u0648\u0646\u0627\u062a (\u0645\u062b\u0644 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a\u060c \u0648\u0645\u0646\u0647\u0627 \u0641\u0631\u0639 418) \u0628\u062a\u0637\u0628\u0639 \u0643\u0644 \u0635\u0646\u0641 \u0641\u064a \u0633\u0637\u0631\u064a\u0646: \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0648\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647.\n- \u062d\u062f\u062f \u0623\u0648\u0644\u0627\u064b \u0627\u062a\u062c\u0627\u0647 \u0627\u0644\u0631\u0628\u0637 \u0641\u064a \u0627\u0644\u0628\u0648\u0646 \u0646\u0641\u0633\u0647 \u0642\u0628\u0644 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u064a \u0635\u0646\u0641:\n  * \u0644\u0648 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0641\u064a \u0642\u0627\u0626\u0645\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0633\u0628\u0648\u0642 \u0628\u0627\u0633\u0645 \u0635\u0646\u0641 \u0641\u0648\u0642\u0647\u060c \u0623\u0648 \u0622\u062e\u0631 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0642\u0628\u0644 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a ("\u0639\u062f\u062f \u0627\u0644\u0642\u0637\u0639" / "\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a") \u0645\u0634 \u0645\u062a\u0628\u0648\u0639 \u0628\u0627\u0633\u0645 \u062a\u062d\u062a\u0647\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 **\u0641\u0648\u0642** \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647: \u0627\u0631\u0628\u0637 \u0643\u0644 \u0627\u0633\u0645 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a **\u062a\u062d\u062a\u0647 \u0645\u0628\u0627\u0634\u0631\u0629**\u060c \u0648\u0625\u064a\u0627\u0643 \u062a\u0631\u0628\u0637\u0647 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a \u0641\u0648\u0642\u0647.\n  * \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a\u060c \u062e\u062f \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0645\u0646 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631.\n- \u0627\u062e\u062a\u0628\u0627\u0631 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u0625\u0644\u0632\u0627\u0645\u064a \u0628\u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0648\u0632\u0648\u0646\u0629: \u0633\u0637\u0631 \u0643\u0645\u064a\u062a\u0647 \u0643\u0633\u0631 \u0639\u0634\u0631\u064a (\u0645\u062b\u0644 0.250 \u0623\u0648 0.492) \u0644\u0627\u0632\u0645 \u064a\u062a\u062d\u0642\u0642 \u0641\u064a\u0647 \u0627\u0644\u0633\u0639\u0631 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 = \u0627\u0644\u0642\u064a\u0645\u0629 (\u0645\u062b\u0644\u0627\u064b 390.00 \xd7 0.250 = 97.50)\u060c \u0648\u0644\u0627\u0632\u0645 \u0627\u0633\u0645\u0647 \u064a\u0643\u0648\u0646 \u0635\u0646\u0641 \u0628\u064a\u062a\u0628\u0627\u0639 \u0628\u0627\u0644\u0648\u0632\u0646 (\u062c\u0628\u0646\u060c \u0645\u062e\u0644\u0644\u060c \u0644\u062d\u0648\u0645\u060c \u0641\u0627\u0643\u0647\u0629...). \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0627\u0644\u0644\u064a \u0631\u0628\u0637\u062a\u0647 \u0628\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u0648\u0632\u0648\u0646 \u0635\u0646\u0641 \u0645\u0639\u0628\u0623 \u0628\u0627\u0644\u0642\u0637\u0639\u0629\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0631\u0628\u0637 \u0645\u0632\u0627\u062d \u0628\u0633\u0637\u0631: \u0635\u062d\u062d \u0627\u0644\u0627\u062a\u062c\u0627\u0647 \u0644\u0643\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641.\n- \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0633\u0639\u0631 \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0644\u0644\u0635\u0646\u0641 \u0647\u0645\u0627 \u0627\u0644\u0644\u064a \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0645\u0631\u062a\u0628\u0637 \u0628\u064a\u0647 \u0628\u0627\u0644\u0638\u0628\u0637. \u0644\u0627 \u062a\u0627\u062e\u062f \u0628\u0627\u0631\u0643\u0648\u062f \u0623\u0648 \u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0635\u0646\u0641 \u0645\u062c\u0627\u0648\u0631.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a 36/13/418/271126\u060c \u0627\u0644\u0627\u0633\u0645 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645):\n  "\u0627\u064a\u0632\u064a\u0633 \u0644\u064a\u0645\u0648\u0646 12 \u0641\u062a\u0644\u0629" \u2190 18.00 / 18.00 / 1 / 6223000470015\n  "\u0643\u0646\u0648\u0631 \u062a\u062a\u0628\u064a\u0644\u0629 \u0627\u0644\u0628\u0637\u0627\u0637\u0633 6 \u062c\u0645 \u0639\u0644\u0628\u0647 \xd7 40 \u0642\u0637\u0639\u0647" \u2190 130.00 / 130.00 / 1 / 6221155141507\n  "\u0631\u0648\u0632 \u062c\u0627\u0631\u062f\u0646 \u0632\u064a\u062a \u0630\u0631\u0629 1.5 \u0644\u062a\u0631" \u2190 195.00 / 195.00 / 1 / 6223006115798\n  "\u0634\u064a\u062f\u0631 \u0637\u0628\u064a\u0639\u064a \u0627\u0635\u0641\u0631 \u0627\u064a\u0631\u0644\u0627\u0646\u062f\u064a" \u2190 97.50 / 390.00 / 0.250 / 2303005000005 (\u0645\u0648\u0632\u0648\u0646: 390 \xd7 0.250 = 97.50 \u2714)\n  \u064a\u0639\u0646\u064a \u0635\u0646\u0641 \u0643\u0646\u0648\u0631 \u0647\u0646\u0627 \u0633\u0639\u0631\u0647 130 \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0647 6221155141507\u060c \u0645\u0634 18.\n'
return B.a.h(a3,"TAG-87")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u062e\u0635\u0645 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0642\u0637 (Printed Discount Only - TAG-87):\n- \u0627\u0644\u062e\u0635\u0645 \u0628\u064a\u062a\u062d\u0633\u0628 \u0628\u0633 \u0644\u0648 \u0641\u064a \u0633\u0637\u0631 "\u062e\u0635\u0645" \u0645\u0637\u0628\u0648\u0639 **\u062a\u062d\u062a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0645\u0628\u0627\u0634\u0631\u0629** (\u0645\u0628\u0644\u063a \u0628\u0639\u0644\u0627\u0645\u0629 \u0646\u0627\u0642\u0635 \u0632\u064a 12.00-)\u060c \u0648\u0642\u0628\u0644 \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647.\n- \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0627\u0644\u0635\u0646\u0641: discountAmount = 0 \u0648 discountPercent = 0 \u0648 originalPrice = price = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0644\u0644\u0642\u0637\u0639\u0629 (\u0627\u0644\u0642\u064a\u0645\u0629 \xf7 \u0627\u0644\u0643\u0645\u064a\u0629). \u0645\u0645\u0646\u0648\u0639 \u062a\u062e\u062a\u0631\u0639 \u062e\u0635\u0645.\n- \u0645\u0645\u0646\u0648\u0639 \u062a\u0627\u062e\u062f \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0635\u0646\u0641 \u062a\u0627\u0646\u064a\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u062a\u062d\u0633\u0628 \u062e\u0635\u0645 \u0645\u0646 \u0643\u0644\u0645\u0629 \u0627\u0644\u0639\u0631\u0636 \u0623\u0648 \u0627\u0644\u0646\u0633\u0628\u0629 \u0627\u0644\u0645\u0643\u062a\u0648\u0628\u0629 \u0641\u064a \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 (\u0632\u064a "\u062e\u0635\u0645 20%") \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647.\n- \u0644\u0648 \u0627\u0644\u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0628\u0627\u0644\u0638\u0628\u0637: price = \u0627\u0644\u0633\u0639\u0631 - \u0627\u0644\u062e\u0635\u0645\u060c originalPrice = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 62/12/224/27112026):\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 \u0628\u0631\u0627\u064a" 77.00 \u0648\u062a\u062d\u062a\u0647\u0627 "12.00-" \u062e\u0635\u0645 \u2190 price 65 \u0648 originalPrice 77 \u0648 discountAmount 12.\n  "\u062f\u0648\u0641 \u0635\u0627\u0628\u0648\u0646 90\u062c\u0645 \u0631\u0648" 45.00 \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647 \u0635\u0646\u0641 \u062a\u0627\u0646\u064a \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u2190 price 45 \u0648 originalPrice 45 \u0648 discountAmount 0 (\u0645\u0634 38).\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 50 \u0645" 77.00 \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647\u0627 \u2190 price 77 \u0648 discountAmount 0 (\u0645\u0634 43).\n'},
jf:function jf(){},
jg:function jg(){},
jh:function jh(){},
ji:function ji(){},
jj:function jj(){},
fm(b1,b2,b3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7=null,a8="isTargetCompany",a9=b1.j(0,"name"),b0=a9==null?a7:B.a.k(J.o(a9))
if(b0==null)b0=""
a9=A.G(b1.j(0,"quantity"))
s=a9==null?a7:B.c.C(a9)
if(s==null)s=1
if(s<=0)s=1
a9=A.G(b1.j(0,"price"))
r=a9==null?a7:a9
if(r==null)r=0
q=A.G(b1.j(0,"originalPrice"))
if(q==null)q=a7
a9=A.G(b1.j(0,"discountAmount"))
p=a9==null?a7:a9
if(p==null)p=0
a9=A.G(b1.j(0,"discountPercent"))
o=a9==null?a7:a9
if(o==null)o=0
a9=A.G(b1.j(0,"totalPrice"))
n=a9==null?a7:a9
if(n==null){a9=A.G(b1.j(0,"totalLinePrice"))
n=a9==null?a7:a9}m=J.L(b1.j(0,"isUnitNormalized"),!0)
if(s>1&&n!=null&&n>0&&r>0){if(Math.abs(n-r)<1.5)a9=q==null||q<=r*1.25
else a9=!1
if(a9)s=1
else{l=B.c.dO(n/r)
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
i=b1.a2(a8)&&b1.j(0,a8)!=null
h=J.L(b1.j(0,a8),!0)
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
if(!h&&b2!=null&&b2.length!==0)for(a9=b2.length,a3=0;a3<b2.length;b2.length===a9||(0,A.y)(b2),++a3){a4=B.a.k(b2[a3]).toLowerCase()
if(a4.length!==0)k=A.O(j,a4,0)
else k=!1
if(k){h=!0
break}}if(!h)h=B.a.h(j,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(j,"\u062a\u0631\u064a\u0632\u0645")||B.a.h(j,"tresem")||B.a.h(j,"\u0643\u0644\u064a\u0631")||B.a.h(j,"clear")||B.a.h(j,"\u0623\u0643\u0633")||B.a.h(j,"\u0627\u0643\u0633")||B.a.h(j,"axe")||B.a.h(j,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(j,"rexona")||B.a.h(j,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(j,"\u0635\u0646\u0633\u0644\u0643")||B.a.h(j,"sunsilk")||B.a.h(j,"\u062f\u0648\u0641")||B.a.h(j,"dove")||B.a.h(j,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a")||B.a.h(j,"lifebuoy")||B.a.h(j,"\u0644\u0648\u0643\u0633")||B.a.h(j,"lux")||B.a.h(j,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(j,"signal")||B.a.h(j,"\u0643\u0644\u0648\u0632 \u0627\u0628")||B.a.h(j,"close up")||B.a.h(j,"\u0641\u0627\u0632\u0644\u064a\u0646")||B.a.h(j,"vaseline")||B.a.h(j,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a")||B.a.h(j,"almarai")||B.a.h(j,"\u0627\u0644\u0636\u062d\u0649")||B.a.h(j,"doha")}a9=b1.j(0,"barcode")
a9=a9==null?a7:B.a.k(J.o(a9))
if(a9==null)a9=""
k=b1.j(0,"barcodeSource")
k=k==null?a7:B.a.k(J.o(k))
if(k==null)k=""
a5=b1.j(0,"barcodeRead")
a5=a5==null?a7:B.a.k(J.o(a5))
if(a5==null)a5=""
a6=b1.j(0,"nameRead")
a6=a6==null?a7:B.a.k(J.o(a6))
return new A.P(b0,r,s,h,a9,q,p,o,k,a5,a6==null?"":a6)},
ma(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9){var s,r
if(a2==null)s=A.mc(h>0?h:g/1000)
else s=a2
if(a1==null)r=A.mb(h>0?h:g/1000)
else r=a1
return new A.bY(a0,b3,b7,b2,b4,i,b5,c,m,a9,b9,g,h,s,r,d,a6,a7,a8,a5,a3,a4,n,q,p,o,k,j,b6,b1,b8,e,l,b,b0,a,f)},
mc(a){var s="\u26a1 \u0641\u0627\u0626\u0642 \u0627\u0644\u0633\u0631\u0639\u0629 (Ultra Fast)"
if(a<=0)return s
if(a<2)return s
if(a<=3.5)return"\ud83d\udfe2 \u0645\u0645\u062a\u0627\u0632 (Excellent)"
if(a<=5)return"\ud83d\udfe1 \u0645\u0642\u0628\u0648\u0644 (Acceptable)"
return"\ud83d\udd34 \u0628\u0637\u064a\u0621 (Slow)"},
mb(a){if(a<=0)return"#00C853"
if(a<2)return"#00C853"
if(a<=3.5)return"#2E7D32"
if(a<=5)return"#F57F17"
return"#D50000"},
oy(c5,c6,c7,c8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9=null,c0="durationMs",c1="durationSeconds",c2=c5.j(0,"extractedProducts"),c3=A.f([],t.c),c4=t.j
if(c4.b(c2)){s=J.a9(c2,new A.eB(c8,c7),t.O)
c3=A.n(s,s.$ti.i("x.E"))}r=c5.j(0,"unfulfilledConditions")
s=t.s
q=A.f([],s)
if(c4.b(r)){p=J.a9(r,new A.eC(),t.N)
p=p.R(0,p.$ti.i("l(x.E)").a(new A.eD()))
q=A.n(p,p.$ti.i("d.E"))}o=J.L(c5.j(0,"isHandwritten"),!0)
p=c5.j(0,"isThermalPosReceipt")
n=A.ew(p==null?!o:p)
m=J.L(c5.j(0,"isTampered"),!0)
l=J.L(c5.j(0,"isScreenCapture"),!0)
p=A.G(c5.j(0,"fraudRiskScore"))
k=p==null?b9:B.c.C(p)
if(k==null)k=o?100:0
j=c5.j(0,"fraudReasons")
i=A.f([],s)
if(c4.b(j)){p=J.a9(j,new A.eE(),t.N)
p=p.R(0,p.$ti.i("l(x.E)").a(new A.eF()))
i=A.n(p,p.$ti.i("d.E"))}if(o&&!B.b.v(i,new A.eG()))B.b.m(i,u.l)
h=typeof c5.j(0,c0)=="number"?B.c.C(A.dg(c5.j(0,c0))):c6
g=typeof c5.j(0,c1)=="number"?A.dg(c5.j(0,c1)):h/1000
f=c5.j(0,"matchedRuleIds")
e=A.f([],s)
if(c4.b(f)){c4=J.a9(f,new A.eH(),t.N)
c4=c4.R(0,c4.$ti.i("l(x.E)").a(new A.eI()))
e=A.n(c4,c4.$ti.i("d.E"))}c4=c5.j(0,"matchedRuleId")
d=c4==null?b9:B.a.k(J.o(c4))
if(d==null)d=""
if(d.length!==0&&!B.b.h(e,d))B.b.aB(e,0,d)
c4=c5.j(0,"isValid")
c4=A.ew(c4==null?!1:c4)
s=c5.j(0,"receiptNumber")
s=s==null?b9:J.o(s)
if(s==null)s=""
p=A.G(c5.j(0,"targetCompanyTotal"))
if(p==null)p=b9
if(p==null)p=0
c=c5.j(0,"receiptDate")
c=c==null?b9:J.o(c)
if(c==null)c=""
b=A.ts(c5.j(0,"receiptTime"))
a=c5.j(0,"storeChainDetected")
a=a==null?b9:J.o(a)
if(a==null){a=c5.j(0,"store_chain_detected")
a=a==null?b9:J.o(a)}if(a==null)a=""
a0=c5.j(0,"branchDetected")
a0=a0==null?b9:J.o(a0)
if(a0==null){a0=c5.j(0,"branch_detected")
a0=a0==null?b9:J.o(a0)}if(a0==null)a0=""
a1=c5.j(0,"isBranchMatched")
a1=A.ew(a1==null?!0:a1)
a2=c5.j(0,"message")
a2=a2==null?b9:J.o(a2)
if(a2==null)a2=""
a3=c5.j(0,"kpiRating")
a3=a3==null?b9:J.o(a3)
a4=c5.j(0,"kpiColorHex")
a4=a4==null?b9:J.o(a4)
a5=A.G(c5.j(0,"chancesEarned"))
a5=a5==null?b9:B.c.C(a5)
if(a5==null)a5=1
a6=c5.j(0,"matchedRuleTitle")
a6=a6==null?b9:J.o(a6)
if(a6==null)a6=""
a7=c5.j(0,"matchedRewardValue")
a7=a7==null?b9:J.o(a7)
if(a7==null)a7=""
a8=A.G(c5.j(0,"matchedRewardAmount"))
if(a8==null)a8=b9
if(a8==null)a8=0
a9=c5.j(0,"matchedRewardType")
a9=a9==null?b9:J.o(a9)
if(a9==null)a9=""
b0=c5.j(0,"storeId")
b0=b0==null?b9:J.o(b0)
if(b0==null){b0=c5.j(0,"store_id")
b0=b0==null?b9:J.o(b0)}if(b0==null)b0=""
b1=c5.j(0,"posNumber")
b1=b1==null?b9:J.o(b1)
if(b1==null){b1=c5.j(0,"pos_number")
b1=b1==null?b9:J.o(b1)}if(b1==null)b1=""
b2=c5.j(0,"taxNumber")
b2=b2==null?b9:J.o(b2)
if(b2==null){b2=c5.j(0,"tax_number")
b2=b2==null?b9:J.o(b2)}if(b2==null)b2=""
b3=c5.j(0,"commercialReg")
b3=b3==null?b9:J.o(b3)
if(b3==null){b3=c5.j(0,"commercial_reg")
b3=b3==null?b9:J.o(b3)}if(b3==null)b3=""
b4=c5.j(0,"hotline")
b4=b4==null?b9:J.o(b4)
if(b4==null)b4=""
b5=c5.j(0,"branchAddress")
b5=b5==null?b9:J.o(b5)
if(b5==null){b5=c5.j(0,"branch_address")
b5=b5==null?b9:J.o(b5)}if(b5==null)b5=""
b6=c5.j(0,"pipelineTierUsed")
b6=b6==null?b9:J.o(b6)
if(b6==null)b6="fast_tier"
b7=A.G(c5.j(0,"aiDurationMs"))
b7=b7==null?b9:B.c.C(b7)
if(b7==null)b7=0
b8=A.G(c5.j(0,"dartDurationMs"))
b8=b8==null?b9:B.c.C(b8)
return A.ma(b7,b5,a0,a5,b3,b8==null?0:b8,h,g,c3,i,k,b4,a1,o,l,m,n,c4,a4,a3,a8,a9,a7,d,e,a6,a2,b6,b1,c,s,b,a,b0,p,b2,q)},
P:function P(a,b,c,d,e,f,g,h,i,j,k){var _=this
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
fn:function fn(a){this.a=a},
bY:function bY(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7){var _=this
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
eB:function eB(a,b){this.a=a
this.b=b},
eC:function eC(){},
eD:function eD(){},
eE:function eE(){},
eF:function eF(){},
eG:function eG(){},
eH:function eH(){},
eI:function eI(){},
eJ:function eJ(){},
cO(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4){return A.q8(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4)},
q8(h0,h1,h2,h3,h4,h5,h6,h7,h8,h9,i0,i1,i2,i3,i4,i5,i6,i7,i8,i9,j0,j1,j2,j3){var s=0,r=A.ch(t.cR),q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6,g7,g8,g9
var $async$cO=A.ck(function(j4,j5){if(j4===1)return A.ce(j5,r)
for(;;)switch(s){case 0:g9={}
g9.a=h7
p=A.mW(i8,i6)
o=new A.e6()
$.l5()
o.bG()
n=g9.b=A.oy(A.q4(h0),j2.gbt(),p.a,j3)
p=n.dy
if(p||!n.fr||n.fx||n.fy){m=A.bC(n.z,!0,t.N)
if(p){if(!B.b.h(m,u.l))B.b.aB(m,0,u.l)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u062d\u0635\u0631\u0627\u064b \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."}else if(n.fx){if(!B.b.h(m,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645"))B.b.aB(m,0,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0648\u062c\u0648\u062f \u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u0634\u0637\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0648\u0627\u0644\u0623\u0633\u0639\u0627\u0631."}else if(n.fy){if(!B.b.h(m,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629"))B.b.aB(m,0,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629. \u064a\u0631\u062c\u0649 \u062a\u0635\u0648\u064a\u0631 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0631\u0642\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0645\u0628\u0627\u0634\u0631\u0629."}else if(!n.fr){if(!B.b.h(m,u.b))B.b.aB(m,0,u.b)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0645\u0639\u062a\u0645\u062f."}else l=""
n=n.cl(0,!1,l.length!==0?l:n.y,m)
g9.b=n
p=n}else p=n
k=!h2
if(k){j=B.a.k(p.b)
i=B.a.h(j,"+")||B.a.h(j," + ")||B.a.h(j," \u0648 ")||B.a.h(j," AND ")||B.a.h(j," and ")
h=p.y
g=B.a.h(h,"\u0628\u0648\u0646\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646\u0627\u062a \u0645\u062f\u0645\u062c\u0629")||B.a.h(h,"\u0641\u0627\u062a\u0648\u0631\u062a\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a")||B.a.h(h,"\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629")
h=p.z
f=B.b.v(h,new A.jo())
if(!i)e=g&&p.a||f
else e=!0
if(e){m=A.bC(h,!0,t.N)
if(!B.b.h(m,u.d))B.b.aB(m,0,u.d)
n=p.cl(0,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0639\u0645\u0644\u064a\u0629: \u063a\u064a\u0631 \u0645\u0633\u0645\u0648\u062d \u0628\u062f\u0645\u062c \u0623\u0648 \u062a\u062c\u0645\u064a\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644 \u0644\u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0642\u064a\u0645\u0629 \u0627\u0644\u0639\u0631\u0636. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629.",m)
g9.b=n
p=n}}d=p.a
if(k&&i0>1&&J.at(p.f)){n=p.az(A.q6(p.f))
g9.b=n
p=n}g9.c=null
c=A.nN(j3)
k=A.r(h7)
h=k.i("af<2>")
e=t.N
h=A.lp(new A.af(h7,h),h.i("b(d.E)").a(new A.jp()),h.i("d.E"),e)
b=A.r(h)
a=b.i("u<d.E>")
a0=A.bB(new A.u(h,b.i("l(d.E)").a(new A.jq()),a),a.i("d.E"))
if(c&&J.at(p.f)){h=J.a9(p.f,new A.jB(a0),t.O)
a1=A.n(h,h.$ti.i("x.E"))
n=p.az(a1)
g9.b=n
p=n}a2=B.a.h(j3,"\u0627\u062f\u0643\u0648")||B.a.h(j3,"\u0625\u062f\u0643\u0648")||B.a.h(j3.toLowerCase(),"adco")
if(a2&&J.at(p.f)){h=J.a9(p.f,new A.jI(),t.O)
a1=A.n(h,h.$ti.i("x.E"))
p=g9.b=p.az(a1)}a3=B.a.h(j3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j3.toLowerCase(),"shoman")||B.a.h(j3.toLowerCase(),"shouman")
a4=B.a.h(j3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(j3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(j3,"\u062f\u0631\u0629")||B.a.h(j3,"\u062f\u0631\u0647")||B.a.h(j3.toLowerCase(),"dorra")||B.a.h(j3.toLowerCase(),"durra")
h=!a3
if((!h||a4)&&J.at(p.f)){b=J.a9(p.f,new A.jJ(),t.O)
a1=A.n(b,b.$ti.i("x.E"))
n=g9.b=p.az(a1)
if(!J.dq(n.f,new A.jK()))g9.b=n.dA(0,"","",B.h,"",0)}if(h8.length!==0)a5=h8
else{p=A.f([],t.d)
for(k=new A.a3(h7,k.i("a3<1,2>")).gu(0);k.l();){a6=k.d
p.push(new A.au(a6.a,a6.b))}a5=p}a7=A.qs(new A.jL(g9,a5))
s=i6.length!==0&&J.at(g9.b.f)?3:4
break
case 3:s=5
return A.bp(A.e1(a5,g9.b.f,i6,null,g9.c),$async$cO)
case 5:a8=j5
p=g9.b
if(a8!==p.f)g9.b=p.az(a8)
case 4:s=A.dZ(i6)&&J.at(g9.b.f)?6:7
break
case 6:s=8
return A.bp(A.c5(i6,g9.b.f),$async$cO)
case 8:i6=j5
case 7:p=j0==="consuming"
if(p){a9=J.dq(i6,A.nP())
k=g9.b
if(!a9){b=A.f([],t.c)
for(a=J.F(g9.b.f);a.l();){b0=a.gn()
if(b0.d)b.push(b0.ah(!1))
else b.push(b0)}a=A.n(g9.b.z,e)
a.push("\u062a\u0639\u0630\u0631 \u0627\u062d\u062a\u0633\u0627\u0628 \u0627\u0644\u0647\u062f\u0627\u064a\u0627: \u062d\u0645\u0644\u0629 \u0634\u0631\u0627\u0626\u062d \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0627 \u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0642\u0627\u0639\u062f\u0629 \u0625\u0646\u0641\u0627\u0642\u060c \u0648\u0644\u0627 \u062a\u064f\u062d\u062a\u0633\u0628 \u0625\u0634\u0627\u0631\u0629 \u0627\u0644\u0634\u0631\u0643\u0629 \u0628\u062f\u064a\u0644\u0627\u064b \u0639\u0646 \u0630\u0644\u0643.")
g9.b=k.dz(0,b,!1,0,a)}else{b1=A.pN(k.f,i6)
b2=A.q_(b1,i6,j0)
g9.b=g9.b.dk(b1,b2.a)}}if(!p){p=g9.b
k=c||a2||!h||a4
g9.b=p.bs(A.q5(k,p.f,p.c))}b3=A.eA(j0)!=="consuming"&&A.ly(i6)
b4=0
if(g9.b.a){p=J.Y(i6)
b5=p.gS(i6)?A.lz(h3,!0,B.m,i2,i6,g9.b,j0):A.f([],t.q)
k=J.a7(b5)
b6=k.v(b5,new A.jM())
b7=k.gS(b5)
if(b6){b8=k.V(b5,0,new A.jN(),t.S)
b4=b8>0?b8:1
if(!(b3&&i2<=1)&&i2>0&&b4>i2)b4=i2}else if(b7){b8=k.V(b5,0,new A.jO(),t.S)
b4=b8>0?b8:1
if(i2>0&&b4>i2)b4=i2}else if(!p.gS(i6)){b9=1
if(i3>0&&g9.b.c>=i3){if(h3)p=i4==="spend"||i4==="both"
else p=!1
if(p){c0=B.c.cq(g9.b.c/i3)
b9=c0>0?c0:1
if(i2>0&&b9>i2)b9=i2}}if(h3)p=i4==="quantity"||i4==="both"
else p=!1
c1=1
if(p){p=J.bX(g9.b.f,new A.jr())
c2=A.n(p,p.$ti.i("d.E"))
c3=B.b.V(c2,0,new A.js(),t.S)
if(c3>1)c1=i2>0&&c3>i2?i2:c3}if(i4==="quantity")b4=c1
else b4=i4==="spend"?b9:Math.max(c1,b9)
if(b4<=0){b4=g9.b.ay
b4=b4>0?b4:1}if(i2>0&&b4>i2)b4=i2}}b4=A.nS(b4,h3,b3,i2)
n=g9.b.dg(b4)
g9.b=n
if(g9.a.a!==0&&J.at(n.f)){p=J.a9(g9.b.f,new A.jt(g9,a5,a7),t.O)
c4=A.n(p,p.$ti.i("x.E"))
n=g9.b.az(c4)
g9.b=n
c5=J.bX(n.f,new A.ju()).V(0,0,new A.jv(),t.i)
p=g9.b
if(c5>p.c)g9.b=p.bs(c5)}c6=A.n1(g9.b.b).length===0?g9.b.k1:""
c7=new A.jn(g9,h5,h6,c6)
if(i7.length!==0){p=t.dj
c8=A.qf(g9.b.b,i7,p)
if(c8==null)c8=A.qg(c6,i7,p)
if(c8!=null&&B.a.k(c8.F("branchName")).length!==0){p=g9.b
c9=p.w
k=c8.F("branchName")
h=B.a.k(c9).length!==0&&c9!==c8.F("branchName")
b=g9.b.y
if(h){h=c8.F("branchName")
h=A.p(b,c9,h)}else h=b
g9.b=p.dj(k,h)}}else c8=null
if(i7.length!==0){p=g9.b
d0=A.b4(p.b+" "+p.w+" "+p.y+" "+p.r,!0)
p=i7.length
k=t.f
h=t.z
b=c8!=null
d2=0
for(;;){if(!(d2<i7.length)){d1=c8
break}d3=i7[d2]
if(b){d1=c8
break}a=d3.a
b0=a.j(0,"receiptSignature")==null?null:new A.bM(A.a_(k.a(a.j(0,"receiptSignature")),e,h))
if(b0==null)b0=null
else{b0=b0.a.j(0,"storeId")
b0=B.a.k(A.j(b0==null?"":b0))}d4=A.b4(B.a.k(b0==null?"":b0),!0)
a=a.j(0,"branchCode")
d5=A.b4(B.a.k(B.a.k(A.j(a==null?"":a))),!0)
if(d4.length!==0&&d4!=="0"){d6=A.e("(?:Store|\u0627\u0644\u0645\u062a\u062c\u0631|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dp(d4)+"\\b|[\\/\\-_]"+A.dp(d4)+"[\\/\\-_]",!1,!1)
if(!d6.b.test(d0))d7=A.O(d0,"/"+d4+"/",0)
else d7=!0}else d7=!1
if(!d7&&d5.length!==0&&d5!=="0"&&d5!=="DEF"){d8=A.e("(?:Store|\u0643\u0648\u062f|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dp(d5)+"\\b|[\\/\\-_]"+A.dp(d5)+"[\\/\\-_]",!1,!1)
if(!d8.b.test(d0))a=A.O(d0,"/"+d5+"/",0)
else a=!0
if(a)d7=!0}if(d7){d1=d3
break}i7.length===p||(0,A.y)(i7);++d2}if(d1!=null){d9=A.mh(d1.F("branchName"),h4)
e0=i1||h4.length===0||d9!=null
e1=d9==null?d1.F("branchName"):d9
p=g9.b
e2=p.w
if(e0){e3=!p.x
if(e3&&B.a.h(p.y,"\u0641\u0631\u0639"))d=!0
k=d1.F("retailChainName").length!==0?d1.F("retailChainName"):g9.b.r
if(e3){h=g9.b
b=i3>0?i3:0
if(h.c>=b)h=J.dr(i6)||J.at(g9.b.f)||g9.b.ch.length!==0
else h=!1}else h=g9.b.a
if(e3){b=g9.b.y
if(B.a.h(b,"\u0641\u0631\u0639"))b="\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f ("+e1+")."}else{b=g9.b.y
if(e2.length!==0)b=A.p(b,e2,e1)}g9.b=p.dw(e1,!0,h,b,k)}else g9.b=p.dq(e1,!1,d1.F("retailChainName").length!==0?d1.F("retailChainName"):g9.b.r)}}if(h4.length!==0){e4=B.a.k(g9.b.w)
e5=A.lb(e4)
e6=A.mh(e4,h4)
e7=c7.$0()
if(e7!=null){p=g9.b
k=p.z
h=A.v(k)
b=h.i("u<1>")
k=A.n(new A.u(k,h.i("l(1)").a(new A.jw()),b),b.i("d.E"))
g9.b=p.ck(e7,!0,k)}else if(e6!=null)g9.b=g9.b.di(e6,!0)
else if(!i1&&e5.length!==0)g9.b=g9.b.dl(!1,!1)}p=g9.b.w
if(B.a.h(p,"(")||B.a.h(p,")")){e8=B.a.k(p)
for(;;){if(!(B.a.D(e8,"(")&&B.a.a6(e8,")")&&B.a.aa("(",e8).gp(0)>1))break
e8=B.a.k(B.a.J(e8,1,e8.length-1))}for(;;){if(!(B.a.D(e8,"(")&&B.a.aa("(",e8).gp(0)>B.a.aa(")",e8).gp(0)))break
e8=B.a.k(B.a.I(e8,1))}for(;;){if(!(B.a.a6(e8,")")&&B.a.aa(")",e8).gp(0)>B.a.aa("(",e8).gp(0)))break
e8=B.a.k(B.a.J(e8,0,e8.length-1))}g9.b=g9.b.df(e8)}if(h5.length!==0){e7=c7.$0()
if(e7!=null&&g9.b.w!==e7){p=g9.b
k=p.z
h=A.v(k)
b=h.i("u<1>")
k=A.n(new A.u(k,h.i("l(1)").a(new A.jx()),b),b.i("d.E"))
g9.b=p.ck(e7,!0,k)}}p=B.a.a5(i9,A.e("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
k=A.v(p)
h=k.i("C<1,b>")
h=new A.C(p,k.i("b(1)").a(new A.jy()),h).R(0,h.i("l(x.E)").a(new A.jz()))
e9=A.n(h,h.$ti.i("d.E"))
p=B.a.k(g9.b.r)
f0=e9.length===0||B.b.v(e9,new A.jA(p.toLowerCase()))
p=g9.b
if(p.x&&f0){p=p.z
k=A.v(p)
h=k.i("u<1>")
f1=A.n(new A.u(p,k.i("l(1)").a(new A.jC()),h),h.i("d.E"))
p=f1.length===0
if(p&&g9.b.z.length!==0)d=!0
if(p)f2=i3>0&&g9.b.c<i3
else f2=!0
p=g9.b
k=!f2
if(k){h=p.y
h=B.a.h(h,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")||B.a.h(h,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629")}else h=!1
g9.b=p.dr(k,h?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d.":p.y,f1)}s=A.dZ(i6)&&J.at(g9.b.f)?9:10
break
case 9:s=11
return A.bp(A.c5(i6,g9.b.f),$async$cO)
case 11:i6=j5
case 10:p=J.Y(i6)
if(p.gS(i6)&&J.at(g9.b.f)){f3=A.lz(h3,!1,B.m,null,i6,g9.b,j0)
k=J.Y(f3)
if(k.gS(f3)){f4=A.ty(f3)
h=g9.b
if(f4>h.c)g9.b=h.bs(f4)
h=p.X(i6,new A.jD())
b=h.$ti
a=t.i
f5=new A.ba(h,b.i("t(1)").a(new A.jE()),b.i("ba<1,t>")).V(0,i3,new A.jF(),a)
b=g9.b
h=f5<=0||b.c>=f5
f1=A.q9(b.z,h)
if(f1.length===0)f2=f5>0&&g9.b.c<f5||!g9.b.x
else f2=!0
f6=k.gE(f3)
h=g9.b
b=!f2
b0=f6.a
f7=b0.b
e=k.ae(f3,new A.jG(),e).H(0," + ")
a=k.V(f3,0,new A.jH(),a)
k=b?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0639\u0631\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a \u0628\u0646\u062c\u0627\u062d ("+f7+").":g9.b.y
g9.b=h.dC(b,a,b0.at,e,b0.a,f7,k,f1)}}if(o.b==null)o.b=$.dY.$0()
f8=o.gbt()
if(j2.b==null)j2.b=$.dY.$0()
f9=j2.gbt()
g0=f9/1000
if(B.a.k(i9).length!==0&&!i1&&h4.length!==0){k=g9.b
if(!k.x){g1=k.w
g1=B.a.k(g1).length!==0?g1:"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f"
q=k.dB(h1,f8,f9,g0,!1,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 ("+g1+") \u0628\u064a\u0646\u0645\u0627 \u0627\u0644\u0639\u0631\u0636 \u0633\u0627\u0631\u064d \u062d\u0635\u0631\u064a\u0627\u064b \u0641\u064a \u0641\u0631\u0648\u0639: ["+B.b.H(h4,"\u060c ")+"].",i5)
s=1
break}}k=j1==null
if(!k||h9!=null){g2=B.a.k(g9.b.d)
if(g2.length!==0){g3=A.tq(g2,h9,j1)
if(g3!=null){g4=k?null:A.dn(j1)
if(g4!=null&&A.kD(g3)<A.kD(g4)){g5=k?null:A.dn(j1)
g6=g5==null?"":""+A.aC(g5)+"/"+A.aD(g5)+"/"+A.ac(g5)
q=g9.b.cm(h1,f8,f9,g0,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g2+") \u0623\u0642\u062f\u0645 \u0645\u0646 \u062a\u0627\u0631\u064a\u062e \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g6+"). \u0627\u0644\u0634\u0631\u0627\u0621 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644 \u0628\u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=h9==null
g7=k?null:A.dn(h9)
if(g7!=null&&A.kD(g3)>A.kD(g7)){g5=k?null:A.dn(h9)
g8=g5==null?"":""+A.aC(g5)+"/"+A.aD(g5)+"/"+A.ac(g5)
q=g9.b.cm(h1,f8,f9,g0,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g2+") \u0645\u062a\u0623\u062e\u0631 \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0646\u0647\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g8+"). \u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0646\u062a\u0647\u0649 \u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=B.a.b3(B.d.t(A.aC(g3)),2,"0")
h=B.a.b3(B.d.t(A.aD(g3)),2,"0")
g9.b=g9.b.dh(k+"/"+h+"/"+A.ac(g3))}}}if(d)g9.b=A.qa(g9.b,p.gS(i6),i3)
q=g9.b.du(h1,f8,f9,g0,i5)
s=1
break
case 1:return A.cf(q,r)}})
return A.cg($async$cO,r)},
qa(a,b,c){var s,r
if(a.a||!a.x||a.z.length!==0||c<=0||a.c>=c)return a
s=new A.jQ()
r="\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 "+A.j(s.$1(a.c))+" \u062c.\u0645\u060c \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 "+A.j(s.$1(c))+" \u062c.\u0645."
return a.dn(r,b?null:A.f([r],t.s))},
q7(a){var s,r
if(B.a.h(a,"\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649")||B.a.h(a,"\u0623\u0642\u0644 \u0645\u0646"))return!0
s=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.p(a,s,"\u0627")
r=A.p(s,"\u0649","\u064a")
s=A.e("(^|[^\\u0621-\\u064A])[\u0648\u0641]?(\u0627\u0644\u062d\u062f|\u0644\u0644\u062d\u062f|\u0628\u0627\u0644\u062d\u062f|\u0644\u062d\u062f|\u0628\u062d\u062f|\u062d\u062f)\\s+(\u0627\u0644)?\u0627\u062f\u0646\u064a",!0,!1)
if(!s.b.test(r))return!1
return!B.b.v(B.aa,B.a.gdd(r))},
q9(a,b){var s=A.v(a),r=s.i("u<1>")
s=A.n(new A.u(a,s.i("l(1)").a(new A.jP(b)),r),r.i("d.E"))
return s},
q5(a,b,c){var s,r,q,p=A.f([],t.c)
for(s=J.F(b);s.l();){r=s.gn()
if(r.d)p.push(r)}q=B.b.V(p,0,new A.jk(),t.i)
if(q>c||a)return q
return p.length!==0&&B.b.ai(p,new A.jl())&&c-q>0.005?q:c},
q6(a){var s,r,q,p,o,n,m,l,k,j,i=J.Y(a)
if(i.gp(a)<=1)return a
s=A.f([],t.c)
for(r=0;r<i.gp(a);++r){q=i.j(a,r)
if(s.length!==0){p=B.b.gaC(s)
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
q4(b5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=null,b4=B.a.k(b5)
if(J.m7(b4,"```json"))b4=J.m8(b4,7)
else if(J.m7(b4,"```"))b4=J.m8(b4,3)
if(J.or(b4,"```"))b4=J.m9(b4,0,J.a1(b4)-3)
b4=J.ow(b4)
r=J.ou(b4,"{")
q=J.ov(b4,"}")
if(r!==-1&&q!==-1&&q>r)b4=J.m9(b4,r,q+1)
try{p=A.a_(t.f.a(B.f.ab(b4,b3)),t.N,t.z)
return p}catch(o){s=A.q3(b4)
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
a2=a2[1]}a2=A.lq(a2==null?"":a2)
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
b1=b1[1]}b1=A.lq(b1==null?"":b1)
if(b1==null)b1=0
if(a==null)b2=b3
else{b2=a.b
if(1>=b2.length)return A.a(b2,1)
b2=b2[1]}if(b2==null)b2=""
return A.ap(["isValid",a0==="true","receiptNumber",a1,"targetCompanyTotal",a2,"receiptDate",a3,"receiptTime",a4,"storeChainDetected",a5,"branchDetected",a6,"isBranchMatched",a7!=="false","message",p,"matchedRuleId",a8,"matchedRuleTitle",a9,"matchedRewardValue",b0,"matchedRewardAmount",b1,"matchedRewardType",b2,"extractedProducts",A.f([],t.c7),"unfulfilledConditions",A.f([],t.s)],t.N,t.z)}},
q3(a){var s,r,q,p,o,n,m,l,k,j,i
try{k=A.e(",\\s*([\\}\\]])",!0,!1)
s=A.p(a,k,"$1")
r=0
q=0
p=!1
o=!1
n=0
for(;;){k=n
j=J.a1(s)
if(typeof k!=="number")return k.b9()
if(!(k<j))break
A:{m=J.ad(s,n)
if(o){o=!1
break A}if(J.L(m,"\\")){o=!0
break A}if(J.L(m,'"')){p=!p
break A}if(!p){if(J.L(m,"{")){k=r
if(typeof k!=="number")return k.aN()
r=k+1}if(J.L(m,"}")){k=r
if(typeof k!=="number")return k.bb()
r=k-1}if(J.L(m,"[")){k=q
if(typeof k!=="number")return k.aN()
q=k+1}if(J.L(m,"]")){k=q
if(typeof k!=="number")return k.bb()
q=k-1}}}k=n
if(typeof k!=="number")return k.aN()
n=k+1}l=new A.bH(A.j(s))
if(p)l.a+='"'
for(;;){k=q
if(typeof k!=="number")return k.af()
if(!(k>0))break
l.a+="]"
k=q
if(typeof k!=="number")return k.bb()
q=k-1}for(;;){k=r
if(typeof k!=="number")return k.af()
if(!(k>0))break
l.a+="}"
k=r
if(typeof k!=="number")return k.bb()
r=k-1}k=l.a
k=A.a_(t.f.a(B.f.ab(k.charCodeAt(0)==0?k:k,null)),t.N,t.z)
return k}catch(i){return null}},
jo:function jo(){},
jp:function jp(){},
jq:function jq(){},
jB:function jB(a){this.a=a},
jm:function jm(a){this.a=a},
jI:function jI(){},
jJ:function jJ(){},
jK:function jK(){},
jL:function jL(a,b){this.a=a
this.b=b},
jM:function jM(){},
jN:function jN(){},
jO:function jO(){},
jr:function jr(){},
js:function js(){},
jt:function jt(a,b,c){this.a=a
this.b=b
this.c=c},
ju:function ju(){},
jv:function jv(){},
jn:function jn(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jw:function jw(){},
jx:function jx(){},
jy:function jy(){},
jz:function jz(){},
jA:function jA(a){this.a=a},
jC:function jC(){},
jD:function jD(){},
jE:function jE(){},
jF:function jF(){},
jG:function jG(){},
jH:function jH(){},
jQ:function jQ(){},
jP:function jP(a){this.a=a},
jk:function jk(){},
jl:function jl(){},
oD(a){var s,r,q,p,o,n,m="brand_words",l="misaligned"
if(a.dy!=null)return"set_backed"
if(a.fx!=null)return"product_scope"
if(a.fr!==!1)return m
if(a.e==="combo_spend"&&B.b.v(a.y,new A.eN()))return m
if(!a.gac())return"no_listed_items"
s=a.as
r=a.Q
q=s.length
p=r.length
if(q!==p)return l
for(o=0;o<q;++o){if(B.a.k(s[o]).length!==0){if(!(o<p))return A.a(r,o)
n=B.a.k(r[o]).length===0}else n=!0
if(n)return l}return null},
oE(a){var s,r,q,p,o,n,m,l,k=A.f(a.slice(0),A.v(a)),j=k.length
if(j===0)return B.K
s=t.W
r=A.S(t.N,s)
for(q=0;q<k.length;k.length===j||(0,A.y)(k),++q){p=k[q]
o=A.oD(p)
if(o!=null)return new A.cp(null,o)
for(n=p.Q,m=0;m<n.length;++m){l=B.a.k(n[m])
r.aD(l,new A.eO(p,m,l))}}return new A.cp(A.mF(new A.af(r,r.$ti.i("af<2>")),s),"campaign_rules")},
cp:function cp(a,b){this.a=a
this.b=b},
eN:function eN(){},
eO:function eO(a,b,c){this.a=a
this.b=b
this.c=c},
mq(a){var s,r,q,p,o,n,m,l,k=t.N,j=A.H(k),i=A.S(k,t.u)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.y)(a),++r){q=A.ai(a[r])
if(q.length===0)continue
j.m(0,B.b.gE(q))
for(p=A.v(q),o=p.i("bI<1>"),n=new A.bI(q,1,null,o),n.cI(q,1,null,p.c),n=new A.aq(n,n.gp(0),o.i("aq<x.E>")),o=o.i("x.E");n.l();){p=n.d
if(p==null)p=o.a(p)
if(p.length>=3){m=$.a0()
m=m.b.test(p)}else m=!0
if(m)continue
m=i.j(0,p)
if(m==null){m=A.H(k)
i.q(0,p,m)
p=m}else p=m
p.m(0,B.b.gE(q))}}k=A.H(k)
for(s=new A.a3(i,i.$ti.i("a3<1,2>")).gu(0);s.l();){l=s.d
p=l.b
if(p.gp(p)>=2)k.m(0,l.a)}return new A.bw(j,k)},
lf(a){var s=A.bv(a),r=A.e("[\u0623\u0625\u0622]",!0,!1)
s=A.p(s,r,"\u0627")
s=A.p(s,"\u0629","\u0647")
s=A.p(s,"\u0649","\u064a")
r=A.e("[^\u0600-\u06ffa-zA-Z0-9]+",!0,!1)
s=A.p(s,r," ")
r=A.e("[\u064b-\u065f\u0670\u0640]",!0,!1)
s=A.p(s,r,"")
r=A.e("\\s+",!0,!1)
return B.a.k(A.p(s,r," ")).toLowerCase()},
bv(a){var s,r,q
for(s=new A.e3(a),r="";s.l();){q=s.d
if(q>=1632&&q<=1641)r+=A.a4(48+q-1632)
else r=q>=1776&&q<=1785?r+A.a4(48+q-1776):r+A.a4(q)}return r.charCodeAt(0)==0?r:r},
ai(a){var s=t.U
s=A.n(new A.u(A.f(A.lf(a).split(" "),t.s),t.Q.a(new A.f0()),s),s.i("d.E"))
return s},
ff(a,b){var s,r,q,p,o,n,m,l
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
lg(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<3||b.length<3)return!1
r=$.a0().b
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
n=A.ln([s,b[q]],t.N)
return n.a===2&&n.h(0,"\u0648")&&n.h(0,"\u064a")}if(Math.abs(s-r)!==1)return!1
s=s>r
m=s?a:b
l=s?b:a
for(s=m.length,p=0;p<s;++p){if(!B.aM.h(0,m[p]))continue
if(B.a.J(m,0,p)+B.a.I(m,p+1)===l)return!0}return!1},
mj(a){return new A.bn(A.oM(a),t.c3)},
oM(a){return function(){var s=a
var r=0,q=1,p=[],o,n
return function $async$mj(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:o=s.length,n=0
case 2:if(!(n<o)){r=4
break}r=s[n]==="\u0648"?5:6
break
case 5:r=7
return b.b=B.a.J(s,0,n)+"\u064a"+B.a.I(s,n+1),1
case 7:case 6:r=s[n]==="\u064a"?8:9
break
case 8:r=10
return b.b=B.a.J(s,0,n)+"\u0648"+B.a.I(s,n+1),1
case 10:case 9:case 3:++n
r=2
break
case 4:return 0
case 1:return b.c=p.at(-1),3}}}},
mo(a){var s,r,q,p,o,n=a.length
if(!B.aK.h(0,n))return!1
s=A.e("^\\d+$",!0,!1)
if(!s.b.test(a))return!1
for(r=n-2,q=0,p=3;r>=0;--r,p=4-p)q+=(a.charCodeAt(r)-48)*p
o=B.d.ak(10-B.d.ak(q,10),10)
s=n-1
if(!(s>=0))return A.a(a,s)
return o===a.charCodeAt(s)-48},
oQ(a,b){var s,r,q,p=a.length,o=b.length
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
oR(a,b){var s,r,q,p=A.e("^\\d{14}$",!0,!1)
if(p.b.test(a)){p=A.e("^\\d{13}$",!0,!1)
p=!p.b.test(b)}else p=!0
if(p)return!1
for(p=a.length,s=0;s<p;s=r){r=s+1
q=A.jb(s,r,p)
if(a.substring(0,s)+a.substring(q)===b)return!0}return!1},
oP(a,b){return $.nV().aa(0,A.bv(b)).v(0,new A.fe(a))},
mp(a,b){var s,r,q,p=A.ai(a),o=A.ai(b)
if(p.length===0||o.length===0)return!1
s=B.b.gE(p)
r=B.b.gE(o)
q=!0
if(s!==r)if(!A.ff(s,r))if(!A.fk(s,r))if(!(p.length>1&&s+p[1]===r))q=o.length>1&&r+o[1]===s
return q},
oT(a,b){var s,r,q=$.a0(),p=A.bv(a)
q=q.b
if(q.test(p))return!1
p=A.bv(b)
if(!q.test(p))return!1
if(A.dv(a)+2>17)return!1
s=A.ai(a)
for(r=0;r<s.length;++r)if(A.mp(B.b.H(B.b.aQ(s,r)," "),b))return!1
return!A.oJ(s,A.ai(b))},
oJ(a,b){var s,r,q,p,o,n,m,l
for(s=a.length,r=0,q=0;q<a.length;a.length===s||(0,A.y)(a),++q,r=l){p=a[q]
o=p.length>=3
for(;;){n=b.length
if(r<n){if(!(r>=0))return A.a(b,r)
n=b[r]
m=!0
if(n!==p)if(!(o&&B.a.D(n,p)))if(!A.ff(p,n)){if(!(r<b.length))return A.a(b,r)
if(!A.lg(p,b[r])){if(!(r<b.length))return A.a(b,r)
n=A.fk(p,b[r])}else n=m}else n=m
else n=m
else n=m
n=!n}else n=!1
if(!n)break;++r}l=r+1
if(r>=b.length)return!1}return!0},
le(a,b,c,d){var s,r,q,p=A.ai(a),o=A.ai(b)
if(o.length===0)return!1
if(A.ld(A.lf(a).length,p,o,d,!1))return!0
if(!c)return!1
s=A.dv(a)
if(A.ld(s,p,o,d,!0))return!0
r=A.fj(p)
q=A.fj(o)
if(r.length===p.length&&q.length===o.length)return!1
return A.ld(s,r,q,d,!0)},
ld(a,b,c,d,e){var s,r
if(A.cq(b,c,1,!1))return!0
if(A.mi(b,c,a,e)||A.oK(b,c))return!0
s=A.eU(b)
r=A.eU(c)
if(A.cq(s,r,1,!0))return!0
return d!=null&&A.oI(a,s,r,d)},
dv(a){var s,r,q=A.bv(a),p=A.e("[\u064b-\u0670\u065f\u0640]",!0,!1)
q=A.p(q,p,"")
p=A.e("\\s+",!0,!1)
s=B.a.k(A.p(q,p," ")).length
r=A.lf(a).length
return s>r?s:r},
fj(a){var s,r,q,p,o,n,m,l=A.f([],t.s)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.y)(a),++r){q=a[r]
for(p=q.length,o=0,n=1;n<p;++n){m=q.charCodeAt(n)
if(m>=48&&m<=57){m=q.charCodeAt(n-1)
m=!(m>=48&&m<=57)}else m=!1
if(m){B.b.m(l,B.a.J(q,o,n))
o=n}}B.b.m(l,B.a.I(q,o))}return l},
eU(a){var s,r,q,p,o,n,m=A.f([],t.s)
for(s=0;s<a.length;++s){r=a[s]
q=$.nX().G(r)
if(q==null){B.b.m(m,r)
continue}p=q.b
if(2>=p.length)return A.a(p,2)
o=p[2]
n=o.length===0
if(!n&&!B.x.h(0,o)){B.b.m(m,r)
continue}if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
B.b.m(m,p)
p=!1
if(n){n=s+1
if(n<a.length){p=a[n]
p=p!=="\u062c"&&B.x.h(0,p)}}if(p)++s}return m},
oH(a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=a1.length,a0=a2.length
if(Math.abs(a-a0)>a3)return a3+1
s=a+1
r=J.mz(s,t.bW)
for(q=a0+1,p=t.S,o=0;o<s;++o)r[o]=A.aB(q,0,!1,p)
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
fk(a,b){var s,r,q,p
if(a===b)return!1
s=$.a0().b
if(!s.test(a))s=s.test(b)
else s=!0
if(s)return!1
a=A.ml(a)
b=A.ml(b)
r=a.length
q=b.length
r=r<q?r:q
if(a===b)return r>=5
if(r<5)return!1
p=r>=8?2:1
return A.oH(a,b,p)<=p},
ml(a){return a.length>4&&B.a.D(a,"\u0627\u0644")?B.a.I(a,2):a},
oI(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h
if(c.length===0||b.length<2)return!1
s=B.b.gE(c)
if(s.length>=3){r=$.a0()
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
else if(h&&q.v(0,new A.eV(s,j)))m=!0
else l=i}}++k}if(!l)break A
if(n.length===1){if(p)return!0
break A}if(A.cq(n,c,m?0:1,!0))return!0}++o}return!1},
cq(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e
if(a.length<2||b.length===0)return!1
s=b.length
r=A.aB(s,!1,!1,t.y)
for(q=0,p=0;p<a.length;++p){o=a[p]
n=$.a0()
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
if(!r[k]){i=$.a0()
if(!(k<n))return A.a(b,k)
n=b[k]
if(!i.b.test(n)){if(!(k<b.length))return A.a(b,k)
n=B.a.D(b[k],o)}else n=j}else n=j
if(n)l=k;++k}}h=!1
if(l<0&&!m){n=p>0
k=0
for(;;){j=b.length
if(!(k<j&&l<0))break
if(!(k<s))return A.a(r,k)
i=!1
if(!r[k]){if(!(k<j))return A.a(b,k)
if(!A.ff(o,b[k])){if(n){if(!(k<b.length))return A.a(b,k)
j=A.lg(o,b[k])}else j=!1
if(!j)if(d){if(!(k<b.length))return A.a(b,k)
j=A.fk(o,b[k])}else j=i
else j=!0}else j=!0}else j=i
if(j){l=k
h=!0}++k}}if(l<0&&!m&&p>0&&o.length>=3)for(n=A.mj(o),j=n.$ti,n=new A.aH(n.a(),j.i("aH<1>")),j=j.c;n.l();){i=n.b
if(i==null)i=j.a(i)
k=0
for(;;){g=b.length
if(!(k<g&&l<0))break
if(!(k<s))return A.a(r,k)
f=!1
if(!r[k]){e=$.a0()
if(!(k<g))return A.a(b,k)
g=b[k]
if(!e.b.test(g)){if(!(k<b.length))return A.a(b,k)
g=B.a.D(b[k],i)}else g=f}else g=f
if(g){l=k
h=!0}++k}if(l>=0)break}if(l<0)return!1
if(h){++q
n=q>c}else n=!1
if(n)return!1
B.b.q(r,l,!0)}return!0},
mi(a,b,c,d){var s,r,q,p,o,n,m,l,k
if(a.length<3)return!1
s=B.b.H(a," ").length
if((d&&c>s?c:s)<17)return!1
r=B.b.gaC(a)
q=r.length
p=!0
if(q!==0)if(q<=2){q=$.a0()
q=q.b.test(r)}else q=p
else q=p
if(q)return!1
o=a.length-1
q=A.lF(a,0,A.bR(o,"count",t.S),A.v(a).c)
n=q.R(0,q.$ti.i("l(x.E)").a(new A.eY())).gp(0)
if(n<2)q=!(d&&n>=1&&o>=3)
else q=!1
if(q)return!1
m=A.aB(b.length,!1,!1,t.y)
for(l=0;l<a.length-1;++l){k=A.du(b,m,new A.eZ(a,l))
if(k<0)return!1
B.b.q(m,k,!0)}return A.du(b,m,new A.f_(r))>=0},
oK(a,b){var s,r,q,p,o,n,m,l
for(s=t.N,r=0;q=r+1,p=a.length,q<p;r=q){if(!(r<p))return A.a(a,r)
o=a[r]
n=a[q]
if(o.length>2&&n.length>2)continue
p=$.a0().b
if(!p.test(o))p=p.test(n)
else p=!0
if(p)continue
m=o+n
if(m.length<4||!B.b.h(b,m))continue
p=A.n(B.b.aR(a,0,r),s)
p.push(m)
B.b.B(p,B.b.aQ(a,r+2))
l=A.v(p)
if(new A.u(p,l.i("l(1)").a(new A.eW()),l.i("u<1>")).gp(0)<2)continue
if(A.cq(p,b,0,!1))return!0}return!1},
oO(a,b){var s,r,q,p,o,n,m,l,k=A.eU(A.ai(a)),j=A.eU(A.ai(b)),i=new A.fd()
for(s=0;r=s+1,q=j.length,r<q;s=r){if(!(s<q))return A.a(j,s)
q=j[s]
if(q.length>=4){p=$.a0()
q=!p.b.test(q)}else q=!1
if(q){if(!(r<j.length))return A.a(j,r)
q=j[r]
if(q.length>=4){p=$.a0()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=j.length
if(!(s<q))return A.a(j,s)
p=j[s]
if(!(r<q))return A.a(j,r)
o=B.b.bv(k,p+j[r])
if(o<0||!i.$2(k,o))continue
if(A.cq(k,A.lc(j,s),0,!1))return!0}for(n=0;m=n+1,q=k.length,m<q;n=m){if(!(n<q))return A.a(k,n)
q=k[n]
if(q.length>=4){p=$.a0()
q=!p.b.test(q)}else q=!1
if(q){if(!(m<k.length))return A.a(k,m)
q=k[m]
if(q.length>=4){p=$.a0()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=k.length
if(!(n<q))return A.a(k,n)
p=k[n]
if(!(m<q))return A.a(k,m)
if(!B.b.h(j,p+k[m]))continue
l=A.lc(k,n)
if(!i.$2(l,n))continue
if(A.cq(l,j,0,!1))return!0}return!1},
lc(a,b){var s,r,q=A.n(B.b.aR(a,0,b),t.N),p=a.length
if(!(b<p))return A.a(a,b)
s=a[b]
r=b+1
if(!(r<p))return A.a(a,r)
q.push(s+a[r])
B.b.B(q,B.b.aQ(a,b+2))
return q},
oN(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.ai(a),h=A.ai(b)
if(i.length<3||A.dv(a)<17)return!1
s=B.b.gaC(i)
if(s.length===2){r=$.a0()
r=r.b.test(s)}else r=!0
if(r)return!1
q=B.b.aR(i,0,i.length-1)
r=A.v(q)
if(new A.u(q,r.i("l(1)").a(new A.f9()),r.i("u<1>")).gp(0)<2)return!1
r=h.length
p=A.aB(r,!1,!1,t.y)
for(o=-1,n=0;m=q.length,n<m;++n){l=A.du(h,p,new A.fa(q,n))
if(l>=0)B.b.q(p,l,!0)
else{if(n===0||o>=0)return!1
o=n}}if(o<0)return!1
k=new A.fc()
if(!(o<m))return A.a(q,o)
j=q[o]
if(!k.$1(j))return!1
for(l=0;l<h.length;++l){if(!(l<r))return A.a(p,l)
m=!0
if(!p[l])if(k.$1(h[l])){if(!(l<h.length))return A.a(h,l)
m=!A.lg(j,h[l])}if(m)continue
B.b.q(p,l,!0)
if(A.du(h,p,new A.fb(s))>=0)return!0
B.b.q(p,l,!1)}return!1},
oU(a,b){var s,r,q,p,o,n,m=A.ai(a),l=A.ai(b)
if(m.length<4||B.b.gaC(m).length!==2)return!1
for(s=0;r=m.length,s+2<r;s=p){if(!(s<r))return A.a(m,s)
q=m[s]
p=s+1
if(!(p<r))return A.a(m,p)
o=m[p]
if(q.length>2&&o.length>2)continue
r=$.a0().b
if(!r.test(q))r=r.test(o)
else r=!0
if(r)continue
n=q+o
if(n.length<4||!B.b.h(l,n))continue
if(A.mi(A.lc(m,s),l,0,!1))return!0}return!1},
oL(a,b,c){var s,r,q=new A.eX(c),p=A.e("^(\\d+)(.*)$",!0,!1)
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
return new A.aU(q,1)}if(r.length===0){r=b+1
q=r<a.length&&q.$1(a[r])}else q=!1
if(q){if(1>=p.length)return A.a(p,1)
q=p[1]
q.toString
return new A.aU(q,2)}return null},
mk(a,b){var s,r,q,p,o,n=A.f([],t.s)
for(s=0;s<a.length;++s){r=A.oL(a,s,b)
if(r==null){if(!(s>=0&&s<a.length))return A.a(a,s)
B.b.m(n,a[s])
continue}if(s>0){q=$.nW()
p=s-1
if(!(p<a.length))return A.a(a,p)
p=a[p]
o=q.b.test(p)}else o=!1
q=r.a
if(o){if(0>=n.length)return A.a(n,-1)
q=n.pop()+"+"+q+"#"}else q+="#"
B.b.m(n,q)
s+=r.b-1}return n},
oS(a,b){var s,r,q,p,o,n=$.m1(),m=A.bv(a)
if(n.b.test(m))return!1
s=A.mk(A.ai(a),!1)
if(!B.b.v(s,new A.fg()))return!1
n=A.v(s)
if(new A.u(s,n.i("l(1)").a(new A.fh()),n.i("u<1>")).gp(0)<2)return!1
r=A.mk(A.ai(b),!0)
q=A.aB(r.length,!1,!1,t.y)
for(n=s.length,p=0;p<s.length;s.length===n||(0,A.y)(s),++p){o=A.du(r,q,new A.fi(s[p]))
if(o<0)return!1
B.b.q(q,o,!0)}return!0},
du(a,b,c){var s,r
for(s=b.length,r=0;r<a.length;++r){if(!(r<s))return A.a(b,r)
if(!b[r]&&c.$1(a[r]))return r}return-1},
f1(a,b,c,d,e){var s,r,q,p,o,n=new A.f8(b,d),m=n.$1(new A.f2(a,e))
if(J.a1(m)!==0||!c)return m
s=n.$1(new A.f3(a,e))
if(J.a1(s)!==0)return s
r=n.$1(new A.f4(a))
if(J.a1(r)!==0)return r
q=n.$1(new A.f5(a))
p=J.Y(q)
if(p.gp(q)!==0)return p.gp(q)===1?q:B.h
o=n.$1(new A.f6(a))
p=J.Y(o)
if(p.gp(o)!==0)return p.gp(o)===1?o:B.h
return n.$1(new A.f7(a))},
mn(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=$.m1(),d=A.bv(a)
if(e.b.test(d))return B.h
s=A.tN(a)
r=A.mr(A.fj(A.ai(s)))
q=A.dv(s)
p=A.S(t.N,t.i)
for(e=b.length,d=c.b,o=1/0,n=0;n<b.length;b.length===e||(0,A.y)(b),++n){m=b[n]
l=B.a.k(m.a)
if(l.length===0)continue
k=A.rZ(r,A.mr(A.fj(A.ai(l))),d,q)
if(k==null)continue
j=B.a.k(m.b)
i=j.length!==0?j:"name:"+l
h=p.j(0,i)
if(h==null||k<h)p.q(0,i,k)
if(k<o)o=k}e=A.f([],t.s)
for(d=new A.a3(p,p.$ti.i("a3<1,2>")).gu(0),g=o+1;d.l();){f=d.d
if(f.b<=g)e.push(f.a)}B.b.al(e)
return e},
mm(a,b){var s,r,q,p=null,o=a.length
if(o===0||o>30)return p
for(s=p,r=0;r<a.length;a.length===o||(0,A.y)(a),++r){q=b.$1(a[r])
if(q.gK(q))return p
if(s==null)s=q
else if(s.gp(s)!==q.gp(q)||!s.de(q))return p}return B.b.gE(a)},
au:function au(a,b){this.a=a
this.b=b},
bw:function bw(a,b){this.a=a
this.b=b},
f0:function f0(){},
fe:function fe(a){this.a=a},
eV:function eV(a,b){this.a=a
this.b=b},
eY:function eY(){},
eZ:function eZ(a,b){this.a=a
this.b=b},
f_:function f_(a){this.a=a},
eW:function eW(){},
fd:function fd(){},
f9:function f9(){},
fa:function fa(a,b){this.a=a
this.b=b},
fc:function fc(){},
fb:function fb(a){this.a=a},
eX:function eX(a){this.a=a},
fg:function fg(){},
fh:function fh(){},
fi:function fi(a){this.a=a},
f8:function f8(a,b){this.a=a
this.b=b},
f2:function f2(a,b){this.a=a
this.b=b},
f3:function f3(a,b){this.a=a
this.b=b},
f4:function f4(a){this.a=a},
f5:function f5(a){this.a=a},
f6:function f6(a){this.a=a},
f7:function f7(a){this.a=a},
mr(a){var s,r,q,p,o,n,m,l,k,j,i=A.f([],t.s)
for(s=!1,r=0;r<a.length;++r){q=$.oh().G(a[r])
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
if(B.q.h(0,a[p])){p=r-2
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
if(B.y.h(0,j)||B.q.h(0,j)){l=j
r=o}else s=k}else s=k
if(B.q.h(0,l)){o=m?"+":""
if(1>=p.length)return A.a(p,1)
B.b.m(i,o+A.j(p[1])+"#")}else{if(1>=p.length)return A.a(p,1)
p=p[1]
p.toString
B.b.m(i,p)
if(l.length!==0&&!B.y.h(0,l))B.b.m(i,l)}}return new A.fl(i,s)},
dh(a){var s,r,q
for(s=new A.bx(a),r=t.e8,s=new A.aq(s,s.gp(0),r.i("aq<A.E>")),r=r.i("A.E");s.l();){q=s.d
if(q==null)q=r.a(q)
if(q>=48&&q<=57)return!0}return!1},
qU(a,b){var s,r
if(a===b)return 0
s=$.co()
if(s.h(0,a)&&s.h(0,b))return 0.5
s=$.oj()
r=s.j(0,a)
return r!=null&&r===s.j(0,b)?0.5:1},
dk(a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=a6.length,a5=a7.length
if(a4-a5<=4)s=!a8&&a5-a4>4
else s=!0
if(s)return 99
s=a5+1
r=t.i
q=A.aB(s,0,!1,r)
p=A.aB(s,0,!1,r)
o=A.aB(s,0,!1,r)
for(n=1;n<=a5;++n){s=n-1
r=p[s]
B.b.q(p,n,r+($.co().h(0,a7.charCodeAt(s))?0.5:1))}for(m=1;m<=a4;++m,l=o,o=q,q=p,p=l){k=a6.charCodeAt(m-1)
s=p.length
if(0>=s)return A.a(p,0)
r=p[0]
j=$.co()
B.b.q(o,0,r+(j.h(0,k)?0.5:1))
r=o.length
if(0>=r)return A.a(o,0)
i=o[0]
for(h=m>1,g=m-2,f=q.length,n=1;n<=a5;++n){e=n-1
d=a7.charCodeAt(e)
if(!(e<s))return A.a(p,e)
c=p[e]+A.qU(k,d)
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
np(a){var s=t.e8
return A.qj(new A.u(new A.bx(a),s.i("l(A.E)").a(new A.kA()),s.i("u<A.E>")))},
tN(a){var s=$.ok(),r=t.gQ.a(new A.l3())
A.q0(0,0,a.length,"startIndex")
return A.tK(a,s,r,0)},
ns(a){var s,r,q,p,o
if(a.length<3)return null
for(s=0;s<3;++s){if(!(s<a.length))return A.a(a,s)
r=a[s]
if(r.length>3||A.dh(r))return null}r=a.length
if(0>=r)return A.a(a,0)
q=a[0]
if(1>=r)return A.a(a,1)
p=a[1]
if(2>=r)return A.a(a,2)
o=q+p+a[2]
return o.length>=6?o:null},
rZ(a,b,c,d){var s,r,q,p={},o=a.a,n=b.a
if(o.length<2||n.length===0||A.dh(B.b.gE(o)))return null
s=c.h(0,B.b.gE(n))
r=s?2:1
q=A.aB(n.length,!1,!1,t.y)
p.a=null
new A.kM(p,o,r,q,n,a,d,s,c,new A.kL(q)).$5(0,0,0,0,!0)
return p.a},
fl:function fl(a,b){this.a=a
this.b=b},
kA:function kA(){},
l3:function l3(){},
kL:function kL(a){this.a=a},
kM:function kM(a,b,c,d,e,f,g,h,i,j){var _=this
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
kN:function kN(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
q1(a){var s,r,q,p=a.as,o=a.Q
if(p.length!==o.length||B.b.v(p,new A.je()))return null
s=A.f([],t.cg)
for(r=0;r<p.length;++r){q=B.a.k(p[r])
if(!(r<o.length))return A.a(o,r)
s.push(new A.d4(B.a.k(o[r]),q))}return s},
mW(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=t.N,c=A.bB(a0,d),b=A.H(d),a=A.H(d)
for(s=a1.length,r=t.s,q=0;q<a1.length;a1.length===s||(0,A.y)(a1),++q){p=a1[q]
o=A.f([],r)
n=p.dy
m=n!=null
n=m?n.r:p.as
l=n.length
k=0
for(;k<n.length;n.length===l||(0,A.y)(n),++k){j=B.a.k(n[k])
if(j.length!==0)o.push(j)}c.B(0,o)
n=A.f([],r)
for(l=p.y,j=l.length,k=0;k<l.length;l.length===j||(0,A.y)(l),++k){i=B.a.k(l[k])
if(i.length!==0)n.push(i)}c.B(0,n)
b.B(0,n)
h=m?null:A.q1(p)
if(h==null||B.b.v(h,new A.jd())){b.B(0,o)
continue}g=A.H(d)
for(o=h.length,k=0;k<h.length;h.length===o||(0,A.y)(h),++k){f=h[k]
n=$.o3()
m=f.b
if(n.b.test(m)&&g.m(0,f.a))b.m(0,m)
else a.m(0,m)}}a.dM(b)
d=A.f([],r)
for(s=A.r(c),r=A.bf(c,c.r,s.c),o=r.$ti.c;r.l();){n=r.d
if(n==null)n=o.a(n)
if(!a.h(0,B.a.k(n)))d.push(n)}e=A.n(c,s.c)
return new A.jc(e,d.length===0?e:d)},
jc:function jc(a,b){this.a=a
this.b=b},
je:function je(){},
jd:function jd(){},
lb(a){if($.la.a>5000)$.la.aw(0)
return $.la.aD(a,new A.eL(a))},
oB(a){var s,r,q,p,o,n,m=A.e("[\\u064B-\\u065F\\u0670\\u0640]",!0,!1)
m=A.p(a.toLowerCase(),m,"")
s=A.e("[\u0623\u0625\u0622]",!0,!1)
m=A.p(m,s,"\u0627")
m=A.p(m,"\u0629","\u0647")
m=A.p(m,"\u0649","\u064a")
m=A.p(m,"\u0624","\u0648")
r=A.p(m,"\u0626","\u064a")
m=A.e("\\s*\\([^)]*\\)|\\s*\\[[^\\]]*\\]",!0,!1)
r=A.p(r,m," ")
for(q=0;q<11;++q){p=B.ac[q]
r=A.p(r,p," ")}m=A.e("[^\\w\\s\\d\\u0600-\\u06FF]",!0,!1)
m=B.a.a5(A.p(r,m," "),A.e("\\s+",!0,!1))
s=A.v(m)
o=s.i("u<1>")
n=A.n(new A.u(m,s.i("l(1)").a(new A.eK()),o),o.i("d.E"))
return B.a.k(B.b.H(n," "))},
eL:function eL(a){this.a=a},
eK:function eK(){},
mh(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.lb(a)
if(g.length===0||b.length===0)return null
s=A.S(t.S,t.N)
for(r=0;r<b.length;++r){q=A.lb(b[r])
if(q.length!==0)s.q(0,r,q)}if(s.a===0)return null
p=s.$ti
o=p.i("a3<1,2>")
n=o.i("l(d.E)")
m=o.i("u<d.E>")
l=m.i("d.E")
k=A.n(new A.u(new A.a3(s,o),n.a(new A.eP(g)),m),l)
j=k.length
if(j===1){p=B.b.gE(k).a
if(!(p>=0&&p<b.length))return A.a(b,p)
return b[p]}if(j>1)return null
i=A.n(new A.u(new A.a3(s,o),n.a(new A.eQ(g)),m),l)
if(i.length!==0){B.b.a4(i,new A.eR())
o=A.v(i)
n=o.i("u<1>")
h=A.n(new A.u(i,o.i("l(1)").a(new A.eS(B.b.gE(i).b.length)),n),n.i("d.E"))
if(h.length===1)if(!new A.af(s,p.i("af<2>")).v(0,new A.eT(B.b.gE(h).b,g))){p=B.b.gE(h).a
if(!(p>=0&&p<b.length))return A.a(b,p)
return b[p]}}return A.oG(g,s,b)},
oF(a,b){if(!B.a.D(b,a)||b.length<=a.length)return!1
return B.a.D(B.a.I(b,a.length)," ")},
oG(a,b,c){var s,r,q,p,o,n,m=A.H(t.S)
for(s=A.r(b).i("b8<1,2>"),r=0;r<14;++r){q=B.ak[r]
if(!A.O(a,q,0))continue
for(p=new A.b8(b,b.r,b.e,s);p.l();){o=p.d
n=o.b
if(A.O(n,q,0))m.m(0,o.a)}}if(m.a!==1)return null
s=m.gE(0)
if(!(s>=0&&s<c.length))return A.a(c,s)
return c[s]},
eP:function eP(a){this.a=a},
eQ:function eQ(a){this.a=a},
eR:function eR(){},
eS:function eS(a){this.a=a},
eT:function eT(a,b){this.a=a
this.b=b},
tq(c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1=864e8,c2=c6==null?c0:A.dn(c6),c3=c5==null?c0:A.dn(c5)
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
b5=A.p(c4,b5,"")
b8=b5}q=b8
if(J.m4(q,"/")){p=J.m6(q,"/")
if(J.a1(p)>=3){o=A.bs(J.ad(p,0))
n=A.bs(J.ad(p,1))
m=A.bs(J.ad(p,2))
b5=m
if(typeof b5!=="number")return b5.b9()
if(b5<100){b5=m
if(typeof b5!=="number")return b5.aN()
m=b5+2000}l=new A.kX(c2,c3)
b5=o
if(typeof b5!=="number")return b5.af()
if(b5>1000){b5=l.$3(o,n,A.bs(J.ad(p,2)))
return b5}b5=o
if(typeof b5!=="number")return b5.af()
if(b5>12){b5=n
if(typeof b5!=="number")return b5.aO()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,n,o)
return b5}b5=n
if(typeof b5!=="number")return b5.af()
if(b5>12){b5=o
if(typeof b5!=="number")return b5.aO()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,o,n)
return b5}k=l.$3(m,n,o)
j=l.$3(m,o,n)
i=new A.ae(Date.now(),0,!1)
h=i.ag(c1)
g=k.Y(h)
f=j.Y(h)
if(g&&!f)return j
if(f&&!g)return k
if(c2!=null||c3!=null){e=c2!=null?A.ab(A.ac(c2),A.aD(c2),A.aC(c2)):A.ab(2000,1,1)
d=c3!=null?A.ab(A.ac(c3),A.aD(c3),A.aC(c3)):A.ab(2100,1,1)
c=!k.a7(e)&&!k.Y(d)
b=!j.a7(e)&&!j.Y(d)
if(b&&!c)return j
if(c&&!b)return k}a=Math.abs(B.d.a1(i.cn(k).a,c1))
a0=Math.abs(B.d.a1(i.cn(j).a,c1))
b5=a0
b6=a
if(typeof b5!=="number")return b5.b9()
if(typeof b6!=="number")return A.tc(b6)
if(b5<b6){b5=a0
if(typeof b5!=="number")return b5.aO()
b5=b5<=60}else b5=!1
if(b5)return j
return k}}else if(J.m4(q,"-")){a1=J.m6(q,"-")
if(J.a1(a1)>=3){a2=A.bs(J.ad(a1,0))
a3=A.bs(J.ad(a1,1))
a4=A.bs(J.ad(a1,2))
a5=new A.kY(c2,c3)
b5=a2
if(typeof b5!=="number")return b5.af()
if(b5>1000){b5=a5.$3(a2,a3,a4)
return b5}else{b5=a4
if(typeof b5!=="number")return b5.b9()
if(b5<100){b5=a4
if(typeof b5!=="number")return b5.aN()
m=b5+2000}else m=a4
a6=m
b5=a2
if(typeof b5!=="number")return b5.af()
if(b5>12){b5=a3
if(typeof b5!=="number")return b5.aO()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a3,a2)
return b5}b5=a3
if(typeof b5!=="number")return b5.af()
if(b5>12){b5=a2
if(typeof b5!=="number")return b5.aO()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a2,a3)
return b5}a7=a5.$3(a6,a3,a2)
a8=a5.$3(a6,a2,a3)
a9=new A.ae(Date.now(),0,!1)
b0=a9.ag(c1)
if(a7.Y(b0)&&!a8.Y(b0))return a8
if(a8.Y(b0)&&!a7.Y(b0))return a7
if(c2!=null||c3!=null){b1=c2!=null?A.ab(A.ac(c2),A.aD(c2),A.aC(c2)):A.ab(2000,1,1)
b2=c3!=null?A.ab(A.ac(c3),A.aD(c3),A.aC(c3)):A.ab(2100,1,1)
b3=!a7.a7(b1)&&!a7.Y(b2)
b4=!a8.a7(b1)&&!a8.Y(b2)
if(b4&&!b3)return a8
if(b3&&!b4)return a7}return a7}}}}catch(b9){}return c0},
kX:function kX(a,b){this.a=a
this.b=b},
kY:function kY(a,b){this.a=a
this.b=b},
ts(a){var s,r,q,p,o,n=$.ol(),m=n.G(B.a.k(A.b4(A.j(a==null?"":a),!0)).toLowerCase())
if(m==null)return""
n=m.b
if(1>=n.length)return A.a(n,1)
s=n[1]
s.toString
r=A.bs(s)
if(2>=n.length)return A.a(n,2)
s=n[2]
s.toString
q=A.bs(s)
if(3>=n.length)return A.a(n,3)
p=n[3]
if(q>59||r>23)return""
if(p!=null&&r<=12){o=B.a.D(p,"p")||p==="\u0645"
if(r===0)return""
n=B.d.ak(r,12)
r=n+(o?12:0)}n=new A.kZ()
return A.j(n.$1(r))+":"+A.j(n.$1(q))},
kZ:function kZ(){},
lE(a){var s=B.a.a5(B.a.k(A.b4(a,!0)),A.e("[\\/\\-\\\\\\s]+",!0,!1)),r=A.v(s),q=r.i("u<1>")
s=A.n(new A.u(s,r.i("l(1)").a(new A.jX()),q),q.i("d.E"))
return s},
n_(a){return a.length!==0&&a!=="0"&&a.toUpperCase()!=="DEF"},
qh(a){var s,r=A.e("(\\d+)$",!0,!1).G(A.b4(B.a.k(a),!0))
if(r==null)s=""
else{s=r.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString}return s},
n0(a){var s,r=A.f([],t.s),q=new A.jV(r)
q.$1(a.F("branchCode"))
s=a.gbz()
s=s==null?null:s.F("storeId")
q.$1(s==null?"":s)
return r},
qe(a,b){var s,r,q,p,o,n=a.gbz()
n=n==null?null:n.F("receiptPattern")
s=B.a.k(n==null?"":n)
if(s.length===0)return null
n=A.lE(s)
r=A.v(n)
q=r.i("C<1,b>")
p=A.n(new A.C(n,r.i("b(1)").a(new A.jU()),q),q.i("x.E"))
o=B.b.b1(p,b.toUpperCase())
if(o<0)return null
return p.length-1-o},
qf(a,b,c){var s,r,q,p,o,n,m,l,k,j=A.lE(a),i=A.v(j),h=i.i("C<1,b>"),g=A.n(new A.C(j,i.i("b(1)").a(new A.jW()),h),h.i("x.E"))
if(g.length<2)return null
s=A.S(t.N,c)
for(j=b.length,r=0;r<b.length;b.length===j||(0,A.y)(b),++r){q=b[r]
for(i=A.n0(q),h=i.length,p=0;p<i.length;i.length===h||(0,A.y)(i),++p){o=i[p]
n=A.qe(q,o)
if(n==null){m=B.b.gaC(g)
l=A.e("^\\d{6,8}$",!0,!1)
if(!l.b.test(m))continue
n=1}m=g.length
k=m-1-n
if(k<0||k>=m)continue
if(!(k>=0&&k<m))return A.a(g,k)
if(g[k]===o){i=q.a.j(0,"id")
s.q(0,B.a.k(A.j(i==null?"":i)),q)
break}}}return s.a===1?new A.af(s,s.$ti.i("af<2>")).gE(0):null},
n1(a){var s,r,q,p=A.lE(a)
if(p.length>=3){s=B.b.gaC(p)
r=A.e("^\\d{6,8}$",!0,!1)
s=!r.b.test(s)}else s=!0
if(s)return""
s=p.length
r=s-2
if(!(r>=0))return A.a(p,r)
q=p[r]
s=A.e("^\\d{1,6}$",!0,!1)
return s.b.test(q)?q:""},
mY(a,b){var s,r,q,p,o,n,m
if(a.length===0)return null
s=A.f([],t.Y)
for(r="_"+a,q=0;q<b.length;++q){p=B.a.k(b[q])
o=A.O(p,"_",0)?B.a.I(p,B.a.b1(p,"_")+1):p
n=!0
if(p!==a)if(!B.a.a6(p,r)){m=A.e("(\\d+)$",!0,!1).G(A.b4(B.a.k(o),!0))
if(m==null)n=""
else{n=m.b
if(1>=n.length)return A.a(n,1)
n=n[1]
n.toString}n=n===a}if(n)B.b.m(s,q)}return s.length===1?B.b.gE(s):null},
n2(a){var s=A.e("^\\D*0*([1-9]\\d{2,5})$",!0,!1).G(B.a.k(A.b4(a,!0)))
if(s==null)s=null
else{s=s.b
if(1>=s.length)return A.a(s,1)
s=s[1]}return s==null?"":s},
qg(a,b,c){var s,r,q,p,o,n=A.n2(a)
if(n.length===0)return null
s=A.S(t.N,c)
for(r=b.length,q=0;q<b.length;b.length===r||(0,A.y)(b),++q){p=b[q]
if(B.b.h(A.n0(p),n)){o=p.a.j(0,"id")
s.q(0,B.a.k(A.j(o==null?"":o)),p)}}return s.a===1?new A.af(s,s.$ti.i("af<2>")).gE(0):null},
mZ(a,b){var s
if(a==null||a>=b.length)return null
if(a>>>0!==a||a>=b.length)return A.a(b,a)
s=B.a.k(b[a])
return s.length===0?null:s},
jX:function jX(){},
jV:function jV(a){this.a=a},
jU:function jU(){},
jW:function jW(){},
px(a,b){var s,r,q,p,o,n=null,m=a.j(0,"productSetVersion"),l=m==null?n:B.a.k(J.o(m))
if(l==null)l=""
if(l.length===0)return n
m=new A.fS()
s=A.G(a.j(0,"productSetCount"))
if(s!=null)B.c.C(s)
s=A.G(a.j(0,"productSetBarcodeCount"))
s=s==null?n:B.c.C(s)
if(s==null)s=0
r=A.G(a.j(0,"productSetNameCount"))
r=r==null?n:B.c.C(r)
if(r==null)r=0
q=a.j(0,"productSetHash")
q=q==null?n:J.o(q)
if(q==null)q=""
p=m.$1(a.j(0,"productSetCoveredBrandTokens"))
o=m.$1(a.j(0,"productSetBrandHints"))
J.L(a.j(0,"productSetMentionsRollOn"),!0)
return new A.fR(l,s,r,q,p,o,m.$1(a.j(0,"productSetBrandsInNames")),b)},
ls(a){var s
if(t.j.b(a)){s=J.a9(a,new A.fK(),t.N)
s=s.R(0,s.$ti.i("l(x.E)").a(new A.fL()))
s=A.n(s,s.$ti.i("d.E"))}else s=B.h
return s},
pt(a){var s
if(!t.f.b(a))return null
s=a.j(0,"type")
s=s==null?null:J.o(s)
if(s==null)s=""
return new A.fJ(s,A.ls(a.j(0,"excludeRuleIds")),A.ls(a.j(0,"brandWords")))},
oC(a){if(!t.f.b(a))return null
return new A.eM(A.ls(a.j(0,"brandWords")))},
pz(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){return new A.V(f,a2,a6,m,c,n,l,d,k,q,a4,a3,a5,a0,a1,r,a,g,h,i,e,s,p,j,o,b)},
mN(b3,b4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5="linkedGifts",a6=null,a7="rewardAmount",a8="rewardType",a9="rewardOptions",b0="matchBrandWords",b1=A.f([],t.ce),b2=t.j
if(b2.b(b3.j(0,a5))){s=J.a9(b2.a(b3.j(0,a5)),new A.fX(),t.G)
s=s.R(0,s.$ti.i("l(x.E)").a(new A.fY()))
b1=A.n(s,s.$ti.i("d.E"))}s=b3.j(0,"linkedGiftId")
r=s==null?a6:J.o(s)
s=b3.j(0,"linkedGiftName")
q=s==null?a6:J.o(s)
if(b1.length===0&&r!=null&&r.length!==0){s=q==null?"":q
p=A.G(b3.j(0,a7))
if(p==null)p=a6
if(p==null)p=0
o=b3.j(0,a8)
o=o==null?a6:J.o(o)
B.b.m(b1,new A.T(r,s,1,p,o==null?"product":o,a6))}s=t.R
p=s.a(b3.j(0,"requiredBrands"))
if(p==null)n=a6
else{p=J.a9(p,new A.fZ(),t.N)
p=p.R(0,p.$ti.i("l(x.E)").a(new A.h0()))
p=A.n(p,p.$ti.i("d.E"))
n=p}if(n==null)n=A.f([],t.s)
p=s.a(b3.j(0,"selectedProductIds"))
if(p==null)m=a6
else{p=J.a9(p,new A.h1(),t.N)
p=p.R(0,p.$ti.i("l(x.E)").a(new A.h2()))
p=A.n(p,p.$ti.i("d.E"))
m=p}if(m==null)m=A.f([],t.s)
p=s.a(b3.j(0,"selectedBarcodes"))
if(p==null)l=a6
else{p=J.a9(p,new A.h3(),t.N)
p=p.R(0,p.$ti.i("l(x.E)").a(new A.h4()))
p=A.n(p,p.$ti.i("d.E"))
l=p}if(l==null)l=A.f([],t.s)
s=s.a(b3.j(0,"selectedProductNames"))
if(s==null)k=a6
else{s=J.a9(s,new A.h5(),t.N)
s=s.R(0,s.$ti.i("l(x.E)").a(new A.h6()))
s=A.n(s,s.$ti.i("d.E"))
k=s}if(k==null)k=A.f([],t.s)
s=b3.j(0,"conditionType")
j=s==null?a6:J.o(s)
if(j==null)j="by_quantity"
s=A.G(b3.j(0,"minSpend"))
i=s==null?a6:s
if(i==null)i=0
s=j==="by_quantity"
h=s?0:i
if(s)g=a6
else{p=A.G(b3.j(0,"maxSpend"))
g=p==null?a6:p}if(s)f=0
else{s=A.G(b3.j(0,"discountTolerance"))
if(s==null)s=a6
f=s==null?0:s}if(b2.b(b3.j(0,a9))){b2=J.ox(b2.a(b3.j(0,a9)),t.f)
s=b2.$ti
s=A.lp(b2,s.i("aZ(d.E)").a(new A.h7()),s.i("d.E"),t.bG)
b2=A.r(s)
p=b2.i("u<d.E>")
e=A.n(new A.u(s,b2.i("l(d.E)").a(new A.h_()),p),p.i("d.E"))}else e=A.f([],t.dM)
b2=b3.j(0,"id")
b2=b2==null?a6:J.o(b2)
if(b2==null)b2=""
s=b3.j(0,"ruleTitle")
s=s==null?a6:J.o(s)
if(s==null)s=""
p=b3.j(0,"triggerProduct")
p=p==null?a6:J.o(p)
if(p==null)p=""
o=A.G(b3.j(0,"minQuantity"))
o=o==null?a6:B.c.C(o)
if(o==null)o=1
d=b3.j(0,"matchMode")
d=d==null?a6:J.o(d)
if(d==null)d="OR"
c=b3.j(0,a8)
c=c==null?a6:J.o(c)
if(c==null)c="free_product"
b=b3.j(0,"rewardValue")
b=b==null?a6:J.o(b)
if(b==null)b=""
a=A.G(b3.j(0,a7))
if(a==null)a=a6
if(a==null)a=0
a0=J.L(b3.j(0,"allowMultipliers"),!1)
a1=b3.j(0,"gameType")
a1=a1==null?a6:J.o(a1)
a2=A.px(b3,b4)
a3=A.kC(b3.j(0,b0))?A.ew(b3.j(0,b0)):a6
a4=A.pt(b3.j(0,"productScope"))
return A.pz(!a0,A.oC(b3.j(0,"brandFallback")),j,f,a1,b2,r,q,b1,a3,d,g,o,h,a4,a2,n,a,e,c,b,s,l,m,k,p)},
eA(a){if((a==null?null:B.a.k(J.o(a)).toLowerCase())==="consuming")return"consuming"
return"exclusive"},
T:function T(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
aZ:function aZ(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
fR:function fR(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.c=b
_.d=c
_.e=d
_.f=e
_.r=f
_.x=g
_.y=h},
fS:function fS(){},
fT:function fT(){},
fU:function fU(){},
fJ:function fJ(a,b,c){this.a=a
this.b=b
this.c=c},
fK:function fK(){},
fL:function fL(){},
eM:function eM(a){this.a=a},
V:function V(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){var _=this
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
h8:function h8(){},
h9:function h9(){},
ha:function ha(){},
hb:function hb(){},
fX:function fX(){},
fY:function fY(){},
fZ:function fZ(){},
h0:function h0(){},
h1:function h1(){},
h2:function h2(){},
h3:function h3(){},
h4:function h4(){},
h5:function h5(){},
h6:function h6(){},
h7:function h7(){},
h_:function h_(){},
kI(a){return A.lP(new A.kJ(a))},
nn(a){return A.lP(new A.kx(a))},
rv(a){$.mL=new A.kH(t.g.a(a))},
tl(){v.G.globalThis.tashilScan={judgeReceipt:A.nn(A.tE()),buildInstructions:A.kI(A.tC()),judgeReading:A.nn(A.tD()),ruleCatalog:A.kI(A.tH()),linesForCatalog:A.kI(A.tF()),originalLines:A.kI(A.tG()),setMemberLoader:A.lP(A.tm())}},
kJ:function kJ(a){this.a=a},
kx:function kx(a){this.a=a},
kw:function kw(){},
kH:function kH(a){this.a=a},
rj(a){return A.a_(t.f.a(a),t.N,t.z)},
bq(a){t.R.a(a)
return a==null?B.af:a},
b1(a){var s,r=A.f([],t.s)
for(s=J.F(A.bq(a));s.l();)r.push(A.j(s.gn()))
return r},
rU(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=t.f,d=t.N,c=t.z,b=A.a_(e.a(B.f.ab(a,null)),d,c)
c=A.a_(e.a(b.j(0,"campaign")),d,c)
s=new A.ef(c)
d=A.G(b.j(0,"imageCount"))
e=d==null?null:B.c.C(d)
if(e==null)e=1
d=s.aM("targetCompany")
r=s.gct()
q=A.b1(c.j(0,"requiredProducts"))
p=A.b1(c.j(0,"registeredBarcodes"))
o=s.bE("registeredProductCount")
n=s.aM("retailChainName")
m=A.b1(c.j(0,"allowedBranches"))
l=J.L(c.j(0,"isAllBranches"),!1)
k=s.gcg()
j=s.aM("customPrompt")
i=J.L(c.j(0,"allowMultipleChances"),!0)
h=s.b6("multiplierBasis","both")
g=s.bE("maxChancesPerReceipt")
f=s.gbC()
return A.q2(J.L(c.j(0,"allowComplementaryReceipts"),!0),i,m,j,e,!l,g,r,h,f,p,k,o,q,n,d)},
kT(a){var s=0,r=A.ch(t.N),q,p,o,n,m,l,k,j,i
var $async$kT=A.ck(function(b,c){if(b===1)return A.ce(c,r)
for(;;)switch(s){case 0:n=t.f
m=t.N
l=t.z
k=A.a_(n.a(B.f.ab(a,null)),m,l)
j=new A.ef(A.a_(n.a(k.j(0,"campaign")),m,l))
if(A.dZ(j.gbC())){q=B.f.Z(A.ap(["error","product_set_unavailable"],m,m),null)
s=1
break}n=A.f([],t.d)
for(m=J.a9(A.bq(k.j(0,"catalog")),A.nR(),t.o),l=m.$ti,m=new A.aq(m,m.gp(0),l.i("aq<x.E>")),l=l.i("x.E");m.l();){p=m.d
if(p==null)p=l.a(p)
o=p.j(0,"name")
o=A.j(o==null?"":o)
p=p.j(0,"barcode")
n.push(new A.au(o,A.j(p==null?"":p)))}i=B.f
s=3
return A.bp(A.py(new A.kU(k,j,n),t.cR),$async$kT)
case 3:q=i.Z(c.aH(),null)
s=1
break
case 1:return A.cf(q,r)}})
return A.cg($async$kT,r)},
nE(a){var s,r,q,p,o,n,m=A.f([],t.n)
for(s=J.F(A.bq(a.j(0,"rules"))),r=t.f,q=t.N,p=t.z;s.l();){o=A.a_(r.a(s.gn()),q,p)
n=a.j(0,"eventId")
m.push(A.mN(o,A.j(n==null?"":n)))}return m},
no(a){var s,r,q,p,o=A.f([],t.d)
for(s=J.a9(A.bq(a),A.nR(),t.o),r=s.$ti,s=new A.aq(s,s.gp(0),r.i("aq<x.E>")),r=r.i("x.E");s.l();){q=s.d
if(q==null)q=r.a(q)
p=q.j(0,"name")
p=A.j(p==null?"":p)
q=q.j(0,"barcode")
o.push(new A.au(p,A.j(q==null?"":q)))}return o},
tj(a){var s,r,q,p,o=null,n=[]
for(s=t.f,r=t.N,q=t.z,p=J.F(A.bq(A.a_(s.a(B.f.ab(a,o)),r,q).j(0,"lines")));p.l();)n.push(A.fm(A.a_(s.a(p.gn()),r,q),o,o))
return B.f.Z(A.ap(["lines",A.rX(n)],r,t.x),o)},
tA(a){var s,r,q=t.N,p=A.oE(A.nE(A.a_(t.f.a(B.f.ab(a,null)),q,t.z))),o=p.a
if(o==null)o=null
else{s=A.v(o)
r=s.i("C<1,B<b,b>>")
o=A.n(new A.C(o,s.i("B<b,b>(1)").a(new A.l2()),r),r.i("x.E"))}return B.f.Z(A.ap(["items",o,"reason",p.b],q,t.X),null)},
tp(a){var s,r,q,p,o,n=null,m=t.f,l=t.N,k=t.z,j=A.a_(m.a(B.f.ab(a,n)),l,k),i=A.S(l,l)
for(s=A.no(j.j(0,"catalog")),r=s.length,q=0;q<s.length;s.length===r||(0,A.y)(s),++q){p=s[q]
i.q(0,p.a,p.b)}s=A.f([],t.bM)
for(r=J.F(A.bq(j.j(0,"lines")));r.l();){o=A.to(A.fm(A.a_(m.a(r.gn()),l,k),n,n),i)
s.push(o==null?n:o.aH())}return B.f.Z(A.ap(["lines",s],l,t.d7),n)},
ez(a2){var s=0,r=A.ch(t.N),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$ez=A.ck(function(a3,a4){if(a3===1){o.push(a4)
s=p}for(;;)switch(s){case 0:e=t.f
d=t.N
c=t.z
b=A.a_(e.a(B.f.ab(a2,null)),d,c)
a=A.nE(b)
a0=A.f([],t.c)
for(l=J.F(A.bq(J.ad(b,"lines")));l.l();)a0.push(A.fm(A.a_(e.a(l.gn()),d,c),null,null))
n=a0
m=A.no(J.ad(b,"catalog"))
p=4
s=J.a1(m)!==0?7:8
break
case 7:a0=n
l=a
k=J.ad(b,"vocabulary")
if(k==null)e=null
else{e.a(k)
e=A.b1(A.a_(k,d,c).j(0,"brands"))
c=A.b1(A.a_(k,d,c).j(0,"common"))
c=new A.bw(A.cA(e,A.v(e).c),A.cA(c,A.v(c).c))
e=c}c=A.G(J.ad(b,"setLookupLines"))
c=c==null?null:B.c.C(c)
if(c==null)c=80
s=9
return A.bp(A.e1(m,a0,l,c,e),$async$ez)
case 9:n=a4
case 8:s=10
return A.bp(A.c5(a,n),$async$ez)
case 10:a=a4
p=2
s=6
break
case 4:p=3
a1=o.pop()
if(A.b3(a1) instanceof A.e_){q=B.f.Z(A.ap(["error","product_set_unavailable"],d,d),null)
s=1
break}else throw a1
s=6
break
case 3:s=2
break
case 6:e=n
c=a
i=A.lz(J.L(J.ad(b,"allowMultipleChances"),!0),!1,e,null,c,null,A.eA(J.ad(b,"spendLadderMode")))
c=J.a7(i)
h=c.V(i,0,new A.kV(),t.S)
e=c.gS(i)
a0=J.L(J.ad(b,"allowMultipleChances"),!0)
l=A.G(J.ad(b,"maxChancesPerReceipt"))
l=l==null?null:B.c.C(l)
if(l==null)l=0
a0=A.nS(h,a0,A.ly(a)&&!J.L(J.ad(b,"spendLadderMode"),"consuming"),l)
l=A.lA(i)
k=A.f([],t.ez)
for(c=c.gu(i),g=t.K;c.l();){f=c.gn()
k.push(A.ap(["id",f.a.a,"times",f.b],d,g))}c=A.f([],t.c7)
for(f=J.F(n);f.l();)c.push(f.gn().aH())
q=B.f.Z(A.ap(["eligible",e,"units",h,"chances",a0,"value",l,"rules",k,"lines",c],d,g),null)
s=1
break
case 1:return A.cf(q,r)
case 2:return A.ce(o.at(-1),r)}})
return A.cg($async$ez,r)},
bM:function bM(a){this.a=a},
ef:function ef(a){this.a=a
this.c=this.b=$},
kU:function kU(a,b,c){this.a=a
this.b=b
this.c=c},
l2:function l2(){},
kV:function kV(){},
tr(a){if(typeof dartPrint=="function"){dartPrint(a)
return}if(typeof console=="object"&&typeof console.log!="undefined"){console.log(a)
return}if(typeof print=="function"){print(a)
return}throw"Unable to print message: "+String(a)},
rX(a){var s,r,q,p,o,n,m,l,k,j=t.gE,i=A.f([],j),h=A.f([],j)
for(j=a.length,s=t.N,r=0;r<a.length;a.length===j||(0,A.y)(a),++r){q=a[r]
p=B.a.k(q.a)
o=B.a.k(q.e)
n=q.gbF()
m=n!=null
if(m){n=A.e("[.,]",!0,!1)
l=A.O(o,n,0)}else l=!1
B.b.m(i,A.ap(["name",p,"barcode",l?"":o],s,s))
if(m&&!l)B.b.m(h,A.ap(["name",p,"barcode",""],s,s))
k=q.gcu()
if(k!=null)n=o.length===0||m
else n=!1
if(n)B.b.m(h,A.ap(["name",k.a,"barcode",""],s,s))}j=A.n(i,t.ck)
B.b.B(j,h)
return j},
lV(a,b){return A.t3(a,t.x.a(b))},
t3(a,b){var s=0,r=A.ch(t.b),q
var $async$lV=A.ck(function(c,d){if(c===1)return A.ce(d,r)
for(;;)switch(s){case 0:q=A.b2(B.o)
s=1
break
case 1:return A.cf(q,r)}})
return A.cg($async$lV,r)},
b4(a,b){var s,r,q,p
for(s=a,r=0;r<10;++r){q=B.a5[r]
p=B.v[r]
s=A.p(s,q,p)
q=B.S[r]
p=B.v[r]
s=A.p(s,q,p)}if(b){q=A.p(s,"\u066b",".")
s=A.p(q,"\u060c",".")}return s},
rT(a,b){var s=B.a.k(a),r=B.a.k(b)
if(s.length===0||r.length===0)return!1
if(s===r)return!0
return A.dm(s,r)},
dm(a,b){var s=B.a.k(a),r=B.a.k(b),q=s.length<=r.length?new A.aU(s,r):new A.aU(r,s),p=q.a,o=q.b,n=$.om()
if(n.b.test(p)){n=$.of()
n=n.b.test(o)&&B.a.D(o,p)}else n=!1
return n},
tb(a,b){var s,r,q=B.a.k(a),p=B.a.k(b),o=A.e("^\\d+$",!0,!1).b
if(o.test(q))o=!o.test(p)
else o=!0
if(o)return!1
s=q.length===14?q:p
r=s===q?p:q
if(s.length!==14||r.length!==13)return!1
return B.a.J(s,1,13)===B.a.J(r,0,12)},
nw(a,b,c){var s=A.p_(a,b+1,0)
while(A.pp(s)!==c)s=s.ag(-864e8)
return s},
rV(a){var s,r,q=a.cA()
if(A.ac(q)<2023)return 2
s=A.nw(A.ac(q),4,5).ag(-72e8)
r=A.nw(A.ac(q),10,4).ag(756e8)
return!q.a7(s)&&q.a7(r)?3:2},
dn(a){var s=a.cA(),r=s.ag(A.mx(A.rV(s),0,0).a)
return A.ab(A.ac(r),A.aD(r),A.aC(r))},
kD(a){return A.ac(a)*1e4+A.aD(a)*100+A.aC(a)},
to(a,b){var s,r=null,q=B.a.k(a.e),p=q.length===0,o=p?r:A.mR(q,b),n=o==null?"":" "+o,m=n.length,l=m>1&&B.a.a6(a.a,n),k=a.a
if(l)k=B.a.J(k,0,k.length-m)
A:{s=a.x
if(""===s)return a.br(k)
if("catalog_name_fill"===s)return r
if("catalog_digit_fix"===s){if(a.y.length===0)return r
break A}if("catalog_fill"===s||"catalog_guess"===s){if(a.z.length!==0||p)return r
break A}return r}return a.dt(a.y,"","",k)}},B={}
var w=[A,J,B]
var $={}
A.lj.prototype={}
J.dF.prototype={
aj(a,b){return a===b},
gM(a){return A.cI(a)},
t(a){return"Instance of '"+A.dX(a)+"'"},
gT(a){return A.bT(A.lQ(this))}}
J.dI.prototype={
t(a){return String(a)},
gM(a){return a?519018:218159},
gT(a){return A.bT(t.y)},
$iM:1,
$il:1}
J.cu.prototype={
aj(a,b){return null==b},
t(a){return"null"},
gM(a){return 0},
$iM:1}
J.Z.prototype={$iX:1}
J.bj.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.dW.prototype={}
J.bJ.prototype={}
J.aw.prototype={
t(a){var s=a[$.nY()]
if(s==null)s=a[$.l4()]
if(s==null)return this.cH(a)
return"JavaScript function for "+J.o(s)},
$ibz:1}
J.cv.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.cw.prototype={
gM(a){return 0},
t(a){return String(a)}}
J.E.prototype={
m(a,b){A.v(a).c.a(b)
a.$flags&1&&A.bW(a,29)
a.push(b)},
aB(a,b,c){var s
A.v(a).c.a(c)
a.$flags&1&&A.bW(a,"insert",2)
s=a.length
if(b>s)throw A.i(A.lC(b,null))
a.splice(b,0,c)},
X(a,b){var s=A.v(a)
return new A.u(a,s.i("l(1)").a(b),s.i("u<1>"))},
B(a,b){var s
A.v(a).i("d<1>").a(b)
a.$flags&1&&A.bW(a,"addAll",2)
if(Array.isArray(b)){this.cM(a,b)
return}for(s=J.F(b);s.l();)a.push(s.gn())},
cM(a,b){var s,r
t.gn.a(b)
s=b.length
if(s===0)return
if(a===b)throw A.i(A.aa(a))
for(r=0;r<s;++r)a.push(b[r])},
ae(a,b,c){var s=A.v(a)
return new A.C(a,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("C<1,2>"))},
H(a,b){var s,r=A.aB(a.length,"",!1,t.N)
for(s=0;s<a.length;++s)this.q(r,s,A.j(a[s]))
return r.join(b)},
V(a,b,c,d){var s,r,q
d.a(b)
A.v(a).A(d).i("1(1,2)").a(c)
s=a.length
for(r=b,q=0;q<s;++q){r=c.$2(r,a[q])
if(a.length!==s)throw A.i(A.aa(a))}return r},
a_(a,b){if(!(b>=0&&b<a.length))return A.a(a,b)
return a[b]},
aR(a,b,c){var s=a.length
if(b>s)throw A.i(A.aj(b,0,s,"start",null))
if(c==null)c=s
else if(c<b||c>s)throw A.i(A.aj(c,b,s,"end",null))
if(b===c)return A.f([],A.v(a))
return A.f(a.slice(b,c),A.v(a))},
aQ(a,b){return this.aR(a,b,null)},
gE(a){if(a.length>0)return a[0]
throw A.i(A.dG())},
gaC(a){var s=a.length
if(s>0)return a[s-1]
throw A.i(A.dG())},
gaP(a){var s=a.length
if(s===1){if(0>=s)return A.a(a,0)
return a[0]}if(s===0)throw A.i(A.dG())
throw A.i(A.pb())},
cp(a,b,c,d){var s
A.v(a).i("1?").a(d)
a.$flags&2&&A.bW(a,"fillRange")
A.jb(b,c,a.length)
for(s=b;s<c;++s)a[s]=d},
v(a,b){var s,r
A.v(a).i("l(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(b.$1(a[r]))return!0
if(a.length!==s)throw A.i(A.aa(a))}return!1},
ai(a,b){var s,r
A.v(a).i("l(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(!b.$1(a[r]))return!1
if(a.length!==s)throw A.i(A.aa(a))}return!0},
a4(a,b){var s,r,q,p,o,n=A.v(a)
n.i("c(1,1)?").a(b)
a.$flags&2&&A.bW(a,"sort")
s=a.length
if(s<2)return
if(b==null)b=J.r5()
if(s===2){r=a[0]
q=a[1]
n=b.$2(r,q)
if(typeof n!=="number")return n.af()
if(n>0){a[0]=q
a[1]=r}return}p=0
if(n.c.b(null))for(o=0;o<a.length;++o)if(a[o]===void 0){a[o]=null;++p}a.sort(A.bS(b,2))
if(p>0)this.d5(a,p)},
al(a){return this.a4(a,null)},
d5(a,b){var s,r=a.length
for(;s=r-1,r>0;r=s)if(a[s]===null){a[s]=void 0;--b
if(b===0)break}},
bv(a,b){var s,r=a.length
if(0>=r)return-1
for(s=0;s<r;++s){if(!(s<a.length))return A.a(a,s)
if(J.L(a[s],b))return s}return-1},
b1(a,b){var s,r=a.length,q=r-1
if(q<0)return-1
q<r
for(s=q;s>=0;--s){if(!(s<a.length))return A.a(a,s)
if(J.L(a[s],b))return s}return-1},
h(a,b){var s
for(s=0;s<a.length;++s)if(J.L(a[s],b))return!0
return!1},
gK(a){return a.length===0},
gS(a){return a.length!==0},
t(a){return A.li(a,"[","]")},
gu(a){return new J.bu(a,a.length,A.v(a).i("bu<1>"))},
gM(a){return A.cI(a)},
gp(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.i(A.ey(a,b))
return a[b]},
q(a,b,c){A.v(a).c.a(c)
a.$flags&2&&A.bW(a)
if(!(b>=0&&b<a.length))throw A.i(A.ey(a,b))
a[b]=c},
cB(a,b){return new A.bL(a,b.i("bL<0>"))},
$iw:1,
$id:1,
$iq:1}
J.dH.prototype={
dR(a){var s,r,q
if(!Array.isArray(a))return null
s=a.$flags|0
if((s&4)!==0)r="const, "
else if((s&2)!==0)r="unmodifiable, "
else r=(s&1)!==0?"fixed, ":""
q="Instance of '"+A.dX(a)+"'"
if(r==="")return q
return q+" ("+r+"length: "+a.length+")"}}
J.fv.prototype={}
J.bu.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=q.length
if(r.b!==p){q=A.y(q)
throw A.i(q)}s=r.c
if(s>=p){r.d=null
return!1}r.d=q[s]
r.c=s+1
return!0},
$iJ:1}
J.c1.prototype={
P(a,b){var s
A.dg(b)
if(a<b)return-1
else if(a>b)return 1
else if(a===b){if(a===0){s=this.gb0(b)
if(this.gb0(a)===s)return 0
if(this.gb0(a))return-1
return 1}return 0}else if(isNaN(a)){if(isNaN(b))return 0
return 1}else return-1},
gb0(a){return a===0?1/a<0:a<0},
C(a){var s
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){s=a<0?Math.ceil(a):Math.floor(a)
return s+0}throw A.i(A.aL(""+a+".toInt()"))},
cq(a){var s,r
if(a>=0){if(a<=2147483647)return a|0}else if(a>=-2147483648){s=a|0
return a===s?s:s-1}r=Math.floor(a)
if(isFinite(r))return r
throw A.i(A.aL(""+a+".floor()"))},
dO(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.i(A.aL(""+a+".round()"))},
aE(a){if(a<0)return-Math.round(-a)
else return Math.round(a)},
av(a,b,c){if(B.d.P(b,c)>0)throw A.i(A.dl(b))
if(this.P(a,b)<0)return b
if(this.P(a,c)>0)return c
return a},
cz(a,b){var s
if(b>20)throw A.i(A.aj(b,0,20,"fractionDigits",null))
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
ak(a,b){var s=a%b
if(s===0)return 0
if(s>0)return s
return s+b},
ar(a,b){if((a|0)===a)if(b>=1||b<-1)return a/b|0
return this.ca(a,b)},
a1(a,b){return(a|0)===a?a/b|0:this.ca(a,b)},
ca(a,b){var s=a/b
if(s>=-2147483648&&s<=2147483647)return s|0
if(s>0){if(s!==1/0)return Math.floor(s)}else if(s>-1/0)return Math.ceil(s)
throw A.i(A.aL("Result of truncating division is "+A.j(s)+": "+A.j(a)+" ~/ "+A.j(b)))},
bm(a,b){var s
if(a>0)s=this.d9(a,b)
else{s=b>31?31:b
s=a>>s>>>0}return s},
d9(a,b){return b>31?0:a>>>b},
gT(a){return A.bT(t.J)},
$iaz:1,
$it:1,
$iay:1}
J.ct.prototype={
gT(a){return A.bT(t.S)},
$iM:1,
$ic:1}
J.dJ.prototype={
gT(a){return A.bT(t.i)},
$iM:1}
J.b7.prototype={
aY(a,b,c){var s=b.length
if(c>s)throw A.i(A.aj(c,0,s,null,null))
return new A.eq(b,a,c)},
aa(a,b){return this.aY(a,b,0)},
a6(a,b){var s=b.length,r=a.length
if(s>r)return!1
return b===this.I(a,r-s)},
a5(a,b){var s
if(typeof b=="string")return A.f(a.split(b),t.s)
else{if(b instanceof A.bA){s=b.e
s=!(s==null?b.e=b.cS():s)}else s=!1
if(s)return A.f(a.split(b.b),t.s)
else return this.cV(a,b)}},
dN(a,b,c,d){var s=A.jb(b,c,a.length)
return a.substring(0,b)+d+a.substring(s)},
cV(a,b){var s,r,q,p,o,n,m=A.f([],t.s)
for(s=J.l7(b,a),s=s.gu(s),r=0,q=1;s.l();){p=s.gn()
o=p.gba()
n=p.gaK()
q=n-o
if(q===0&&r===o)continue
B.b.m(m,this.J(a,r,o))
r=n}if(r<a.length||q>0)B.b.m(m,this.I(a,r))
return m},
D(a,b){var s=b.length
if(s>a.length)return!1
return b===a.substring(0,s)},
J(a,b,c){return a.substring(b,A.jb(b,c,a.length))},
I(a,b){return this.J(a,b,null)},
k(a){var s,r,q,p=a.trim(),o=p.length
if(o===0)return p
if(0>=o)return A.a(p,0)
if(p.charCodeAt(0)===133){s=J.pg(p,1)
if(s===o)return""}else s=0
r=o-1
if(!(r>=0))return A.a(p,r)
q=p.charCodeAt(r)===133?J.ph(p,r):o
if(s===0&&q===o)return p
return p.substring(s,q)},
cF(a,b){var s,r
if(0>=b)return""
if(b===1||a.length===0)return a
if(b!==b>>>0)throw A.i(B.J)
for(s=a,r="";;){if((b&1)===1)r=s+r
b=b>>>1
if(b===0)break
s+=s}return r},
b3(a,b,c){var s=b-a.length
if(s<=0)return a
return this.cF(c,s)+a},
bv(a,b){var s=a.indexOf(b,0)
return s},
b1(a,b){var s=a.length,r=b.length
if(s+r>s)s-=r
return a.lastIndexOf(b,s)},
cj(a,b,c){var s
t.eh.a(b)
s=a.length
if(c>s)throw A.i(A.aj(c,0,s,null,null))
return A.O(a,b,c)},
h(a,b){return this.cj(a,b,0)},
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
gT(a){return A.bT(t.N)},
gp(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.i(A.ey(a,b))
return a[b]},
$iM:1,
$iaz:1,
$ic4:1,
$ib:1}
A.cz.prototype={
t(a){return"LateInitializationError: "+this.a}}
A.bx.prototype={
gp(a){return this.a.length},
j(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.a(s,b)
return s.charCodeAt(b)}}
A.jR.prototype={}
A.w.prototype={}
A.x.prototype={
gu(a){var s=this
return new A.aq(s,s.gp(s),A.r(s).i("aq<x.E>"))},
gK(a){return this.gp(this)===0},
H(a,b){var s,r,q,p=this,o=p.gp(p)
if(b.length!==0){if(o===0)return""
s=A.j(p.a_(0,0))
if(o!==p.gp(p))throw A.i(A.aa(p))
for(r=s,q=1;q<o;++q){r=r+b+A.j(p.a_(0,q))
if(o!==p.gp(p))throw A.i(A.aa(p))}return r.charCodeAt(0)==0?r:r}else{for(q=0,r="";q<o;++q){r+=A.j(p.a_(0,q))
if(o!==p.gp(p))throw A.i(A.aa(p))}return r.charCodeAt(0)==0?r:r}},
X(a,b){return this.R(0,A.r(this).i("l(x.E)").a(b))},
ae(a,b,c){var s=A.r(this)
return new A.C(this,s.A(c).i("1(x.E)").a(b),s.i("@<x.E>").A(c).i("C<1,2>"))}}
A.bI.prototype={
cI(a,b,c,d){var s,r=this.b
A.cN(r,"start")
s=this.c
if(s!=null){A.cN(s,"end")
if(r>s)throw A.i(A.aj(r,0,s,"start",null))}},
gcW(){var s=J.a1(this.a),r=this.c
if(r==null||r>s)return s
return r},
gda(){var s=J.a1(this.a),r=this.b
if(r>s)return s
return r},
gp(a){var s,r=J.a1(this.a),q=this.b
if(q>=r)return 0
s=this.c
if(s==null||s>=r)return r-q
return s-q},
a_(a,b){var s=this,r=s.gda()+b
if(b<0||r>=s.gcW())throw A.i(A.fu(b,s.gp(0),s,null,"index"))
return J.m5(s.a,r)}}
A.aq.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=J.Y(q),o=p.gp(q)
if(r.b!==o)throw A.i(A.aa(q))
s=r.c
if(s>=o){r.d=null
return!1}r.d=p.a_(q,s);++r.c
return!0},
$iJ:1}
A.ba.prototype={
gu(a){return new A.cC(J.F(this.a),this.b,A.r(this).i("cC<1,2>"))},
gp(a){return J.a1(this.a)}}
A.b5.prototype={$iw:1}
A.cC.prototype={
l(){var s=this,r=s.b
if(r.l()){s.a=s.c.$1(r.gn())
return!0}s.a=null
return!1},
gn(){var s=this.a
return s==null?this.$ti.y[1].a(s):s},
$iJ:1}
A.C.prototype={
gp(a){return J.a1(this.a)},
a_(a,b){return this.b.$1(J.m5(this.a,b))}}
A.u.prototype={
gu(a){return new A.bK(J.F(this.a),this.b,this.$ti.i("bK<1>"))}}
A.bK.prototype={
l(){var s,r
for(s=this.a,r=this.b;s.l();)if(r.$1(s.gn()))return!0
return!1},
gn(){return this.a.gn()},
$iJ:1}
A.jY.prototype={
gu(a){var s=this.a
return new A.cS(s.gu(s),this.b,A.r(this).i("cS<1>"))}}
A.cS.prototype={
l(){if(--this.b>=0)return this.a.l()
this.b=-1
return!1},
gn(){if(this.b<0){this.$ti.c.a(null)
return null}return this.a.gn()},
$iJ:1}
A.jS.prototype={
gu(a){var s=this.a
return new A.cQ(s.gu(s),this.b,A.r(this).i("cQ<1>"))}}
A.cQ.prototype={
l(){var s,r
for(s=this.a,r=0;r<this.b;++r)s.l()
this.b=0
return s.l()},
gn(){return this.a.gn()},
$iJ:1}
A.bL.prototype={
gu(a){return new A.cV(J.F(this.a),this.$ti.i("cV<1>"))}}
A.cV.prototype={
l(){var s,r
for(s=this.a,r=this.$ti.c;s.l();)if(r.b(s.gn()))return!0
return!1},
gn(){return this.$ti.c.a(this.a.gn())},
$iJ:1}
A.W.prototype={
sp(a,b){throw A.i(A.aL("Cannot change the length of a fixed-length list"))},
m(a,b){A.aO(a).i("W.E").a(b)
throw A.i(A.aL("Cannot add to a fixed-length list"))}}
A.bm.prototype={
q(a,b,c){A.r(this).i("bm.E").a(c)
throw A.i(A.aL("Cannot modify an unmodifiable list"))},
sp(a,b){throw A.i(A.aL("Cannot change the length of an unmodifiable list"))},
m(a,b){A.r(this).i("bm.E").a(b)
throw A.i(A.aL("Cannot add to an unmodifiable list"))}}
A.c7.prototype={}
A.en.prototype={
gp(a){return J.a1(this.a)},
a_(a,b){var s=J.a1(this.a)
if(0>b||b>=s)A.b2(A.fu(b,s,this,null,"index"))
return b}}
A.cB.prototype={
j(a,b){return this.a2(b)?J.ad(this.a,A.al(b)):null},
gp(a){return J.a1(this.a)},
gad(){return new A.en(this.a)},
gK(a){return J.dr(this.a)},
a2(a){return A.ex(a)&&a>=0&&a<J.a1(this.a)},
a3(a,b){var s,r,q,p
this.$ti.i("~(c,1)").a(b)
s=this.a
r=J.Y(s)
q=r.gp(s)
for(p=0;p<q;++p){b.$2(p,r.j(s,p))
if(q!==r.gp(s))throw A.i(A.aa(s))}}}
A.aU.prototype={$r:"+(1,2)",$s:1}
A.d4.prototype={
gbn(){return this.a},
gaL(){return this.b},
$r:"+barcode,name(1,2)",
$s:2}
A.ak.prototype={$r:"+brands,company(1,2)",$s:3}
A.cb.prototype={$r:"+eligibleNet,invoiceNet(1,2)",$s:4}
A.d5.prototype={$r:"+indices,results(1,2)",$s:5}
A.bg.prototype={
gaL(){return this.a},
$r:"+name,size(1,2)",
$s:6}
A.cr.prototype={
gK(a){return this.gp(this)===0},
t(a){return A.lo(this)},
$iB:1}
A.by.prototype={
gp(a){return this.b.length},
gd0(){var s=this.$keys
if(s==null){s=Object.keys(this.a)
this.$keys=s}return s},
a2(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
j(a,b){if(!this.a2(b))return null
return this.b[this.a[b]]},
a3(a,b){var s,r,q,p
this.$ti.i("~(1,2)").a(b)
s=this.gd0()
r=this.b
for(q=s.length,p=0;p<q;++p)b.$2(s[p],r[p])}}
A.bN.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c
if(r>=s.b){s.d=null
return!1}s.d=s.a[r]
s.c=r+1
return!0},
$iJ:1}
A.c0.prototype={
m(a,b){A.r(this).c.a(b)
A.mu()},
bB(a,b){A.mu()}}
A.an.prototype={
gp(a){return this.b},
gK(a){return this.b===0},
gS(a){return this.b!==0},
gu(a){var s,r=this,q=r.$keys
if(q==null){q=Object.keys(r.a)
r.$keys=q}s=q
return new A.bN(s,s.length,r.$ti.i("bN<1>"))},
h(a,b){if(typeof b!="string")return!1
if("__proto__"===b)return!1
return this.a.hasOwnProperty(b)}}
A.b6.prototype={
gp(a){return this.a.length},
gK(a){return this.a.length===0},
gS(a){return this.a.length!==0},
gu(a){var s=this.a
return new A.bN(s,s.length,this.$ti.i("bN<1>"))},
d_(){var s,r,q,p,o=this,n=o.$map
if(n==null){n=new A.cx(o.$ti.i("cx<1,1>"))
for(s=o.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.y)(s),++q){p=s[q]
n.q(0,p,p)}o.$map=n}return n},
h(a,b){return this.d_().a2(b)}}
A.fG.prototype={
$0(){return B.c.cq(1000*this.a.now())},
$S:29}
A.cP.prototype={}
A.jZ.prototype={
a9(a){var s,r,q=this,p=new RegExp(q.a).exec(a)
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
A.cH.prototype={
t(a){return"Null check operator used on a null value"}}
A.dK.prototype={
t(a){var s,r=this,q="NoSuchMethodError: method not found: '",p=r.b
if(p==null)return"NoSuchMethodError: "+r.a
s=r.c
if(s==null)return q+p+"' ("+r.a+")"
return q+p+"' on '"+s+"' ("+r.a+")"}}
A.ea.prototype={
t(a){var s=this.a
return s.length===0?"Error":"Error: "+s}}
A.fF.prototype={
t(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.cs.prototype={}
A.d7.prototype={
t(a){var s,r=this.b
if(r!=null)return r
r=this.a
s=r!==null&&typeof r==="object"?r.stack:null
return this.b=s==null?"":s},
$iah:1}
A.bi.prototype={
t(a){var s=this.constructor,r=s==null?null:s.name
return"Closure '"+A.nU(r==null?"unknown":r)+"'"},
$ibz:1,
gdV(){return this},
$C:"$1",
$R:1,
$D:null}
A.dw.prototype={$C:"$0",$R:0}
A.dx.prototype={$C:"$2",$R:2}
A.e8.prototype={}
A.e5.prototype={
t(a){var s=this.$static_name
if(s==null)return"Closure of unknown static method"
return"Closure '"+A.nU(s)+"'"}}
A.c_.prototype={
aj(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.c_))return!1
return this.$_target===b.$_target&&this.a===b.a},
gM(a){return(A.m_(this.a)^A.cI(this.$_target))>>>0},
t(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.dX(this.a)+"'")}}
A.e4.prototype={
t(a){return"RuntimeError: "+this.a}}
A.aP.prototype={
gp(a){return this.a},
gK(a){return this.a===0},
gad(){return new A.aQ(this,A.r(this).i("aQ<1>"))},
a2(a){var s,r
if(typeof a=="string"){s=this.b
if(s==null)return!1
return s[a]!=null}else if(typeof a=="number"&&(a&0x3fffffff)===a){r=this.c
if(r==null)return!1
return r[a]!=null}else return this.dI(a)},
dI(a){var s=this.d
if(s==null)return!1
return this.b_(s[this.aZ(a)],a)>=0},
B(a,b){A.r(this).i("B<1,2>").a(b).a3(0,new A.fw(this))},
j(a,b){var s,r,q,p,o=null
if(typeof b=="string"){s=this.b
if(s==null)return o
r=s[b]
q=r==null?o:r.b
return q}else if(typeof b=="number"&&(b&0x3fffffff)===b){p=this.c
if(p==null)return o
r=p[b]
q=r==null?o:r.b
return q}else return this.dJ(b)},
dJ(a){var s,r,q=this.d
if(q==null)return null
s=q[this.aZ(a)]
r=this.b_(s,a)
if(r<0)return null
return s[r].b},
q(a,b,c){var s,r,q=this,p=A.r(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"){s=q.b
q.bH(s==null?q.b=q.bj():s,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){r=q.c
q.bH(r==null?q.c=q.bj():r,b,c)}else q.dK(b,c)},
dK(a,b){var s,r,q,p,o=this,n=A.r(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=o.bj()
r=o.aZ(a)
q=s[r]
if(q==null)s[r]=[o.bk(a,b)]
else{p=o.b_(q,a)
if(p>=0)q[p].b=b
else q.push(o.bk(a,b))}},
aD(a,b){var s,r,q=this,p=A.r(q)
p.c.a(a)
p.i("2()").a(b)
if(q.a2(a)){s=q.j(0,a)
return s==null?p.y[1].a(s):s}r=b.$0()
q.q(0,a,r)
return r},
aw(a){var s=this
if(s.a>0){s.b=s.c=s.d=s.e=s.f=null
s.a=0
s.bX()}},
a3(a,b){var s,r,q=this
A.r(q).i("~(1,2)").a(b)
s=q.e
r=q.r
while(s!=null){b.$2(s.a,s.b)
if(r!==q.r)throw A.i(A.aa(q))
s=s.c}},
bH(a,b,c){var s,r=A.r(this)
r.c.a(b)
r.y[1].a(c)
s=a[b]
if(s==null)a[b]=this.bk(b,c)
else s.b=c},
bX(){this.r=this.r+1&1073741823},
bk(a,b){var s=this,r=A.r(s),q=new A.fA(r.c.a(a),r.y[1].a(b))
if(s.e==null)s.e=s.f=q
else s.f=s.f.c=q;++s.a
s.bX()
return q},
aZ(a){return J.aW(a)&1073741823},
b_(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.L(a[r].a,b))return r
return-1},
t(a){return A.lo(this)},
bj(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
$ill:1}
A.fw.prototype={
$2(a,b){var s=this.a,r=A.r(s)
s.q(0,r.c.a(a),r.y[1].a(b))},
$S(){return A.r(this.a).i("~(1,2)")}}
A.fA.prototype={}
A.aQ.prototype={
gp(a){return this.a.a},
gK(a){return this.a.a===0},
gu(a){var s=this.a
return new A.b9(s,s.r,s.e,this.$ti.i("b9<1>"))}}
A.b9.prototype={
gn(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.aa(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.a
r.c=s.c
return!0}},
$iJ:1}
A.af.prototype={
gp(a){return this.a.a},
gu(a){var s=this.a
return new A.ax(s,s.r,s.e,this.$ti.i("ax<1>"))}}
A.ax.prototype={
gn(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.aa(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.b
r.c=s.c
return!0}},
$iJ:1}
A.a3.prototype={
gp(a){return this.a.a},
gu(a){var s=this.a
return new A.b8(s,s.r,s.e,this.$ti.i("b8<1,2>"))}}
A.b8.prototype={
gn(){var s=this.d
s.toString
return s},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.i(A.aa(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=new A.U(s.a,s.b,r.$ti.i("U<1,2>"))
r.c=s.c
return!0}},
$iJ:1}
A.cx.prototype={
aZ(a){return A.t_(a)&1073741823},
b_(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.L(a[r].a,b))return r
return-1}}
A.kP.prototype={
$1(a){return this.a(a)},
$S:22}
A.kQ.prototype={
$2(a,b){return this.a(a,b)},
$S:65}
A.kR.prototype={
$1(a){return this.a(A.h(a))},
$S:47}
A.aG.prototype={
t(a){return this.cc(!1)},
cc(a){var s,r,q,p,o,n=this.cY(),m=this.bV(),l=(a?"Record ":"")+"("
for(s=n.length,r="",q=0;q<s;++q,r=", "){l+=r
p=n[q]
if(typeof p=="string")l=l+p+": "
if(!(q<m.length))return A.a(m,q)
o=m[q]
l=a?l+A.mJ(o):l+A.j(o)}l+=")"
return l.charCodeAt(0)==0?l:l},
cY(){var s,r=this.$s
while($.kn.length<=r)B.b.m($.kn,null)
s=$.kn[r]
if(s==null){s=this.cR()
B.b.q($.kn,r,s)}return s},
cR(){var s,r,q,p=this.$r,o=p.indexOf("("),n=p.substring(1,o),m=p.substring(o),l=m==="()"?0:m.replace(/[^,]/g,"").length+1,k=t.K,j=J.mz(l,k)
for(s=0;s<l;++s)j[s]=s
if(n!==""){r=n.split(",")
s=r.length
for(q=l;s>0;){--q;--s
B.b.q(j,q,r[s])}}return A.mF(j,k)}}
A.aT.prototype={
bV(){return[this.a,this.b]},
aj(a,b){if(b==null)return!1
return b instanceof A.aT&&this.$s===b.$s&&J.L(this.a,b.a)&&J.L(this.b,b.b)},
gM(a){return A.mG(this.$s,this.a,this.b,B.i)}}
A.bA.prototype={
t(a){return"RegExp/"+this.a+"/"+this.b.flags},
gbY(){var s=this,r=s.c
if(r!=null)return r
r=s.b
return s.c=A.mB(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"g")},
cS(){var s,r=this.a
if(!B.a.h(r,"("))return!1
s=this.b.unicode?"u":""
return new RegExp("(?:)|"+r,s).exec("").length>1},
G(a){var s=this.b.exec(a)
if(s==null)return null
return new A.d_(s)},
aY(a,b,c){var s=b.length
if(c>s)throw A.i(A.aj(c,0,s,null,null))
return new A.ec(this,b,c)},
aa(a,b){return this.aY(0,b,0)},
cX(a,b){var s,r=this.gbY()
if(r==null)r=A.b0(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.d_(s)},
$ic4:1,
$iqb:1}
A.d_.prototype={
gba(){return this.b.index},
gaK(){var s=this.b
return s.index+s[0].length},
L(a){var s=this.b
if(!(a<s.length))return A.a(s,a)
return s[a]},
$iaY:1,
$ibG:1}
A.ec.prototype={
gu(a){return new A.c9(this.a,this.b,this.c)}}
A.c9.prototype={
gn(){var s=this.d
return s==null?t.e.a(s):s},
l(){var s,r,q,p,o,n,m=this,l=m.b
if(l==null)return!1
s=m.c
r=l.length
if(s<=r){q=m.a
p=q.cX(l,s)
if(p!=null){m.d=p
o=p.gaK()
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
$iJ:1}
A.e7.prototype={
gaK(){return this.a+this.c.length},
L(a){if(a!==0)A.b2(A.lC(a,null))
return this.c},
$iaY:1,
gba(){return this.a}}
A.eq.prototype={
gu(a){return new A.er(this.a,this.b,this.c)}}
A.er.prototype={
l(){var s,r,q=this,p=q.c,o=q.b,n=o.length,m=q.a,l=m.length
if(p+n>l){q.d=null
return!1}s=m.indexOf(o,p)
if(s<0){q.c=l+1
q.d=null
return!1}r=s+n
q.d=new A.e7(s,o)
q.c=r===q.c?r+1:r
return!0},
gn(){var s=this.d
s.toString
return s},
$iJ:1}
A.ki.prototype={}
A.c2.prototype={
gT(a){return B.aP},
$iM:1}
A.cF.prototype={}
A.dM.prototype={
gT(a){return B.aQ},
$iM:1}
A.c3.prototype={
gp(a){return a.length},
$iaA:1}
A.cD.prototype={
j(a,b){A.bh(b,a,a.length)
return a[b]},
q(a,b,c){A.aN(c)
a.$flags&2&&A.bW(a)
A.bh(b,a,a.length)
a[b]=c},
$iw:1,
$id:1,
$iq:1}
A.cE.prototype={
q(a,b,c){A.al(c)
a.$flags&2&&A.bW(a)
A.bh(b,a,a.length)
a[b]=c},
$iw:1,
$id:1,
$iq:1}
A.dN.prototype={
gT(a){return B.aR},
$iM:1}
A.dO.prototype={
gT(a){return B.aS},
$iM:1}
A.dP.prototype={
gT(a){return B.aT},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.dQ.prototype={
gT(a){return B.aU},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.dR.prototype={
gT(a){return B.aV},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.dS.prototype={
gT(a){return B.aX},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.dT.prototype={
gT(a){return B.aY},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.cG.prototype={
gT(a){return B.aZ},
gp(a){return a.length},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.dU.prototype={
gT(a){return B.b_},
gp(a){return a.length},
j(a,b){A.bh(b,a,a.length)
return a[b]},
$iM:1}
A.d0.prototype={}
A.d1.prototype={}
A.d2.prototype={}
A.d3.prototype={}
A.aR.prototype={
i(a){return A.dd(v.typeUniverse,this,a)},
A(a){return A.nj(v.typeUniverse,this,a)}}
A.ej.prototype={}
A.et.prototype={
t(a){return A.aI(this.a,null)}}
A.ei.prototype={
t(a){return this.a}}
A.d9.prototype={$ibb:1}
A.k1.prototype={
$1(a){var s=this.a,r=s.a
s.a=null
r.$0()},
$S:27}
A.k0.prototype={
$1(a){var s,r
this.a.a=t.M.a(a)
s=this.b
r=this.c
s.firstChild?s.removeChild(r):s.appendChild(r)},
$S:38}
A.k2.prototype={
$0(){this.a.$0()},
$S:16}
A.k3.prototype={
$0(){this.a.$0()},
$S:16}
A.d8.prototype={
cJ(a,b){if(self.setTimeout!=null)self.setTimeout(A.bS(new A.kt(this,b),0),a)
else throw A.i(A.aL("`setTimeout()` not found."))},
cK(a,b){if(self.setTimeout!=null)self.setInterval(A.bS(new A.ks(this,a,Date.now(),b),0),a)
else throw A.i(A.aL("Periodic timer."))},
$iaS:1}
A.kt.prototype={
$0(){this.a.c=1
this.b.$0()},
$S:4}
A.ks.prototype={
$0(){var s,r=this,q=r.a,p=q.c+1,o=r.b
if(o>0){s=Date.now()-r.c
if(s>(p+1)*o)p=B.d.ar(s,o)}q.c=p
r.d.$1(q)},
$S:16}
A.ed.prototype={
bp(a){var s,r=this,q=r.$ti
q.i("1/?").a(a)
if(a==null)a=q.c.a(a)
if(!r.b)r.a.bI(a)
else{s=r.a
if(q.i("ao<1>").b(a))s.bJ(a)
else s.bO(a)}},
bq(a,b){var s=this.a
if(this.b)s.bf(new A.am(a,b))
else s.bc(new A.am(a,b))}}
A.ky.prototype={
$1(a){return this.a.$2(0,a)},
$S:15}
A.kz.prototype={
$2(a,b){this.a.$2(1,new A.cs(a,t.l.a(b)))},
$S:45}
A.kK.prototype={
$2(a,b){this.a(A.al(a),b)},
$S:54}
A.aH.prototype={
gn(){var s=this.b
return s==null?this.$ti.c.a(s):s},
d6(a,b){var s,r,q
a=A.al(a)
b=b
s=this.a
for(;;)try{r=s(this,a,b)
return r}catch(q){b=q
a=1}},
l(){var s,r,q,p,o=this,n=null,m=0
for(;;){s=o.d
if(s!=null)try{if(s.l()){o.b=s.gn()
return!0}else o.d=null}catch(r){n=r
m=1
o.d=null}q=o.d6(m,n)
if(1===q)return!0
if(0===q){o.b=null
p=o.e
if(p==null||p.length===0){o.a=A.ne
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
o.a=A.ne
throw n
return!1}if(0>=p.length)return A.a(p,-1)
o.a=p.pop()
m=1
continue}throw A.i(A.jT("sync*"))}return!1},
dW(a){var s,r,q=this
if(a instanceof A.bn){s=a.a()
r=q.e
if(r==null)r=q.e=[]
B.b.m(r,q.a)
q.a=s
return 2}else{q.d=J.F(a)
return 2}},
$iJ:1}
A.bn.prototype={
gu(a){return new A.aH(this.a(),this.$ti.i("aH<1>"))}}
A.am.prototype={
t(a){return A.j(this.a)},
$iR:1,
gaI(){return this.b}}
A.eg.prototype={
bq(a,b){var s=this.a
if((s.a&30)!==0)throw A.i(A.jT("Future already completed"))
s.bc(A.r4(a,b))},
ci(a){return this.bq(a,null)}}
A.cW.prototype={
bp(a){var s,r=this.$ti
r.i("1/?").a(a)
s=this.a
if((s.a&30)!==0)throw A.i(A.jT("Future already completed"))
s.bI(r.i("1/").a(a))}}
A.bd.prototype={
dL(a){if((this.c&15)!==6)return!0
return this.b.b.aG(t.al.a(this.d),a.a,t.y,t.K)},
dG(a){var s,r=this,q=r.e,p=null,o=t.z,n=t.K,m=a.a,l=r.b.b
if(t.B.b(q))p=l.cw(q,m,a.b,o,n,t.l)
else p=l.aG(t.A.a(q),m,o,n)
try{o=r.$ti.i("2/").a(p)
return o}catch(s){if(t.eK.b(A.b3(s))){if((r.c&1)!==0)throw A.i(A.bZ("The error handler of Future.then must return a value of the returned future's type","onError"))
throw A.i(A.bZ("The error handler of Future.catchError must return a value of the future's type","onError"))}else throw s}}}
A.a5.prototype={
b7(a,b,c){var s,r,q,p=this.$ti
p.A(c).i("1/(2)").a(a)
s=$.N
if(s===B.e){if(b!=null&&!t.B.b(b)&&!t.A.b(b))throw A.i(A.l8(b,"onError",u.c))}else{a=s.b5(a,c.i("0/"),p.c)
if(b!=null)b=A.rn(b,s)}r=new A.a5($.N,c.i("a5<0>"))
q=b==null?1:3
this.aS(new A.bd(r,q,a,b,p.i("@<1>").A(c).i("bd<1,2>")))
return r},
dP(a,b){return this.b7(a,null,b)},
cb(a,b,c){var s,r=this.$ti
r.A(c).i("1/(2)").a(a)
s=new A.a5($.N,c.i("a5<0>"))
this.aS(new A.bd(s,19,a,b,r.i("@<1>").A(c).i("bd<1,2>")))
return s},
d8(a){this.a=this.a&1|16
this.c=a},
aT(a){this.a=a.a&30|this.a&1
this.c=a.c},
aS(a){var s,r=this,q=r.a
if(q<=3){a.a=t.F.a(r.c)
r.c=a}else{if((q&4)!==0){s=t._.a(r.c)
if((s.a&24)===0){s.aS(a)
return}r.aT(s)}r.b.aq(new A.k8(r,a))}},
c_(a){var s,r,q,p,o,n,m=this,l={}
l.a=a
if(a==null)return
s=m.a
if(s<=3){r=t.F.a(m.c)
m.c=a
if(r!=null){q=a.a
for(p=a;q!=null;p=q,q=o)o=q.a
p.a=r}}else{if((s&4)!==0){n=t._.a(m.c)
if((n.a&24)===0){n.c_(a)
return}m.aT(n)}l.a=m.aW(a)
m.b.aq(new A.kc(l,m))}},
aV(){var s=t.F.a(this.c)
this.c=null
return this.aW(s)},
aW(a){var s,r,q
for(s=a,r=null;s!=null;r=s,s=q){q=s.a
s.a=r}return r},
bO(a){var s,r=this
r.$ti.c.a(a)
s=r.aV()
r.a=8
r.c=a
A.ca(r,s)},
cQ(a){var s,r,q,p=this
if((a.a&16)!==0){s=p.b
r=a.b
s=!(s===r||s.gao()===r.gao())}else s=!1
if(s)return
q=p.aV()
p.aT(a)
A.ca(p,q)},
bf(a){var s=this.aV()
this.d8(a)
A.ca(this,s)},
bI(a){var s=this.$ti
s.i("1/").a(a)
if(s.i("ao<1>").b(a)){this.bJ(a)
return}this.cN(a)},
cN(a){var s=this
s.$ti.c.a(a)
s.a^=2
s.b.aq(new A.ka(s,a))},
bJ(a){A.lH(this.$ti.i("ao<1>").a(a),this,!1)
return},
bc(a){this.a^=2
this.b.aq(new A.k9(this,a))},
$iao:1}
A.k8.prototype={
$0(){A.ca(this.a,this.b)},
$S:4}
A.kc.prototype={
$0(){A.ca(this.b,this.a.a)},
$S:4}
A.kb.prototype={
$0(){A.lH(this.a.a,this.b,!0)},
$S:4}
A.ka.prototype={
$0(){this.a.bO(this.b)},
$S:4}
A.k9.prototype={
$0(){this.a.bf(this.b)},
$S:4}
A.kf.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this,j=null
try{q=k.a.a
j=q.b.b.aF(t.fO.a(q.d),t.z)}catch(p){s=A.b3(p)
r=A.br(p)
if(k.c&&t.t.a(k.b.a.c).a===s){q=k.a
q.c=t.t.a(k.b.a.c)}else{q=s
o=r
if(o==null)o=A.l9(q)
n=k.a
n.c=new A.am(q,o)
q=n}q.b=!0
return}if(j instanceof A.a5&&(j.a&24)!==0){if((j.a&16)!==0){q=k.a
q.c=t.t.a(j.c)
q.b=!0}return}if(j instanceof A.a5){m=k.b.a
l=new A.a5(m.b,m.$ti)
j.b7(new A.kg(l,m),new A.kh(l),t.H)
q=k.a
q.c=l
q.b=!1}},
$S:4}
A.kg.prototype={
$1(a){this.a.cQ(this.b)},
$S:27}
A.kh.prototype={
$2(a,b){A.b0(a)
t.l.a(b)
this.a.bf(new A.am(a,b))},
$S:79}
A.ke.prototype={
$0(){var s,r,q,p,o,n,m,l
try{q=this.a
p=q.a
o=p.$ti
n=o.c
m=n.a(this.b)
q.c=p.b.b.aG(o.i("2/(1)").a(p.d),m,o.i("2/"),n)}catch(l){s=A.b3(l)
r=A.br(l)
q=s
p=r
if(p==null)p=A.l9(q)
o=this.a
o.c=new A.am(q,p)
o.b=!0}},
$S:4}
A.kd.prototype={
$0(){var s,r,q,p,o,n,m,l=this
try{s=t.t.a(l.a.a.c)
p=l.b
if(p.a.dL(s)&&p.a.e!=null){p.c=p.a.dG(s)
p.b=!1}}catch(o){r=A.b3(o)
q=A.br(o)
p=t.t.a(l.a.a.c)
if(p.a===r){n=l.b
n.c=p
p=n}else{p=r
n=q
if(n==null)n=A.l9(p)
m=l.b
m.c=new A.am(p,n)
p=m}p.b=!0}},
$S:4}
A.ee.prototype={}
A.ep.prototype={}
A.Q.prototype={}
A.cc.prototype={
bl(a,b,c){var s,r,q,p,o,n,m,l,k,j
t.l.a(c)
l=this.gbi()
s=l.a
if(s===B.e){A.kE(b,c)
return}r=l.b
q=s.ga0()
k=s.gcv()
k.toString
p=k
o=$.N
try{$.N=p
r.$5(s,q,a,b,c)
$.N=o}catch(j){n=A.b3(j)
m=A.br(j)
$.N=o
k=b===n?c:m
p.bl(s,n,k)}},
$im:1}
A.eh.prototype={
gbR(){var s=this.at
return s==null?this.at=new A.cd(this):s},
ga0(){return this.ax.gbR()},
gao(){return this.as.a},
bD(a){var s,r,q
t.M.a(a)
try{this.aF(a,t.H)}catch(q){s=A.b3(q)
r=A.br(q)
this.bl(this,A.b0(s),t.l.a(r))}},
bo(a,b){return new A.k5(this,this.b4(b.i("0()").a(a),b),b)},
cf(a,b,c){return new A.k6(this,this.b5(b.i("@<0>").A(c).i("1(2)").a(a),b,c),c,b)},
ce(a){return new A.k4(this,this.b4(t.M.a(a),t.H))},
j(a,b){var s,r=this.ay,q=r.j(0,b)
if(q!=null||r.a2(b))return q
s=this.ax.j(0,b)
if(s!=null)r.q(0,b,s)
return s},
bu(a,b){this.bl(this,a,t.l.a(b))},
cr(a,b){var s=this.Q,r=s.a
return s.b.$5(r,r.ga0(),this,a,b)},
aF(a,b){var s,r
b.i("0()").a(a)
s=this.a
r=s.a
return s.b.$1$4(r,r.ga0(),this,a,b)},
aG(a,b,c,d){var s,r
c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
s=this.b
r=s.a
return s.b.$2$5(r,r.ga0(),this,a,b,c,d)},
cw(a,b,c,d,e,f){var s,r
d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
s=this.c
r=s.a
return s.b.$3$6(r,r.ga0(),this,a,b,c,d,e,f)},
b4(a,b){var s,r
b.i("0()").a(a)
s=this.d
r=s.a
return s.b.$1$4(r,r.ga0(),this,a,b)},
b5(a,b,c){var s,r
b.i("@<0>").A(c).i("1(2)").a(a)
s=this.e
r=s.a
return s.b.$2$4(r,r.ga0(),this,a,b,c)},
bA(a,b,c,d){var s,r
b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)
s=this.f
r=s.a
return s.b.$3$4(r,r.ga0(),this,a,b,c,d)},
co(a,b){var s=this.r,r=s.a
if(r===B.e)return null
return s.b.$5(r,r.ga0(),this,a,b)},
aq(a){var s,r
t.M.a(a)
s=this.w
r=s.a
return s.b.$4(r,r.ga0(),this,a)},
gc5(){return this.a},
gc7(){return this.b},
gc6(){return this.c},
gc2(){return this.d},
gc3(){return this.e},
gc1(){return this.f},
gbS(){return this.r},
gc8(){return this.w},
gbQ(){return this.x},
gbP(){return this.y},
gc0(){return this.z},
gbT(){return this.Q},
gbi(){return this.as},
gcv(){return this.ax},
gbW(){return this.ay}}
A.k5.prototype={
$0(){return this.a.aF(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.k6.prototype={
$1(a){var s=this,r=s.c
return s.a.aG(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.k4.prototype={
$0(){return this.a.bD(this.b)},
$S:4}
A.eo.prototype={
gc5(){return B.b8},
gc7(){return B.ba},
gc6(){return B.b9},
gc2(){return B.b7},
gc3(){return B.b2},
gc1(){return B.bc},
gbS(){return B.b4},
gc8(){return B.bb},
gbQ(){return B.b3},
gbP(){return B.b1},
gc0(){return B.b6},
gbT(){return B.b5},
gbi(){return B.b0},
gcv(){return null},
gbW(){return $.oe()},
gbR(){var s=$.ko
return s==null?$.ko=new A.cd(this):s},
ga0(){var s=$.ko
return s==null?$.ko=new A.cd(this):s},
gao(){return this},
bD(a){var s,r,q
t.M.a(a)
try{if(B.e===$.N){a.$0()
return}A.kG(null,null,this,a,t.H)}catch(q){s=A.b3(q)
r=A.br(q)
A.kE(A.b0(s),t.l.a(r))}},
bo(a,b){return new A.kq(this,b.i("0()").a(a),b)},
cf(a,b,c){return new A.kr(this,b.i("@<0>").A(c).i("1(2)").a(a),c,b)},
ce(a){return new A.kp(this,t.M.a(a))},
j(a,b){return null},
bu(a,b){A.kE(a,t.l.a(b))},
cr(a,b){return A.nx(null,null,this,a,b)},
aF(a,b){b.i("0()").a(a)
if($.N===B.e)return a.$0()
return A.kG(null,null,this,a,b)},
aG(a,b,c,d){c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
if($.N===B.e)return a.$1(b)
return A.lS(null,null,this,a,b,c,d)},
cw(a,b,c,d,e,f){d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
if($.N===B.e)return a.$2(b,c)
return A.nB(null,null,this,a,b,c,d,e,f)},
b4(a,b){return b.i("0()").a(a)},
b5(a,b,c){return b.i("@<0>").A(c).i("1(2)").a(a)},
bA(a,b,c,d){return b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)},
co(a,b){return null},
aq(a){A.nC(null,null,this,t.M.a(a))}}
A.kq.prototype={
$0(){return this.a.aF(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.kr.prototype={
$1(a){var s=this,r=s.c
return s.a.aG(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.kp.prototype={
$0(){return this.a.bD(this.b)},
$S:4}
A.cd.prototype={$iD:1}
A.kF.prototype={
$0(){A.p3(this.a,this.b)},
$S:4}
A.ev.prototype={$ieb:1}
A.cX.prototype={
gp(a){return this.a},
gK(a){return this.a===0},
gad(){return new A.cY(this,A.r(this).i("cY<1>"))},
a2(a){var s=this.cU(a)
return s},
cU(a){var s=this.d
if(s==null)return!1
return this.am(this.bU(s,a),a)>=0},
j(a,b){var s,r,q
if(typeof b=="string"&&b!=="__proto__"){s=this.b
r=s==null?null:A.n8(s,b)
return r}else if(typeof b=="number"&&(b&1073741823)===b){q=this.c
r=q==null?null:A.n8(q,b)
return r}else return this.cZ(b)},
cZ(a){var s,r,q=this.d
if(q==null)return null
s=this.bU(q,a)
r=this.am(s,a)
return r<0?null:s[r+1]},
q(a,b,c){var s,r,q=this,p=A.r(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
q.bL(s==null?q.b=A.lI():s,b,c)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
q.bL(r==null?q.c=A.lI():r,b,c)}else q.d7(b,c)},
d7(a,b){var s,r,q,p,o=this,n=A.r(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=A.lI()
r=o.au(a)
q=s[r]
if(q==null){A.lJ(s,r,[a,b]);++o.a
o.e=null}else{p=o.am(q,a)
if(p>=0)q[p+1]=b
else{q.push(a,b);++o.a
o.e=null}}},
a3(a,b){var s,r,q,p,o,n,m=this,l=A.r(m)
l.i("~(1,2)").a(b)
s=m.bM()
for(r=s.length,q=l.c,l=l.y[1],p=0;p<r;++p){o=s[p]
q.a(o)
n=m.j(0,o)
b.$2(o,n==null?l.a(n):n)
if(s!==m.e)throw A.i(A.aa(m))}},
bM(){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.e
if(h!=null)return h
h=A.aB(i.a,null,!1,t.z)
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
bL(a,b,c){var s=A.r(this)
s.c.a(b)
s.y[1].a(c)
if(a[b]==null){++this.a
this.e=null}A.lJ(a,b,c)},
au(a){return J.aW(a)&1073741823},
bU(a,b){return a[this.au(b)]},
am(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;r+=2)if(J.L(a[r],b))return r
return-1}}
A.cY.prototype={
gp(a){return this.a.a},
gK(a){return this.a.a===0},
gu(a){var s=this.a
return new A.cZ(s,s.bM(),this.$ti.i("cZ<1>"))}}
A.cZ.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.b,q=s.c,p=s.a
if(r!==p.e)throw A.i(A.aa(p))
else if(q>=r.length){s.d=null
return!1}else{s.d=r[q]
s.c=q+1
return!0}},
$iJ:1}
A.be.prototype={
gu(a){var s=this,r=new A.aF(s,s.r,A.r(s).i("aF<1>"))
r.c=s.e
return r},
gp(a){return this.a},
gK(a){return this.a===0},
gS(a){return this.a!==0},
h(a,b){var s,r
if(typeof b=="string"&&b!=="__proto__"){s=this.b
if(s==null)return!1
return t.V.a(s[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){r=this.c
if(r==null)return!1
return t.V.a(r[b])!=null}else return this.cT(b)},
cT(a){var s=this.d
if(s==null)return!1
return this.am(s[this.au(a)],a)>=0},
gE(a){var s=this.e
if(s==null)throw A.i(A.jT("No elements"))
return A.r(this).c.a(s.a)},
m(a,b){var s,r,q=this
A.r(q).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
return q.bK(s==null?q.b=A.lK():s,b)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
return q.bK(r==null?q.c=A.lK():r,b)}else return q.cL(b)},
cL(a){var s,r,q,p=this
A.r(p).c.a(a)
s=p.d
if(s==null)s=p.d=A.lK()
r=p.au(a)
q=s[r]
if(q==null)s[r]=[p.be(a)]
else{if(p.am(q,a)>=0)return!1
q.push(p.be(a))}return!0},
bB(a,b){var s=this
if(typeof b=="string"&&b!=="__proto__")return s.c4(s.b,b)
else if(typeof b=="number"&&(b&1073741823)===b)return s.c4(s.c,b)
else return s.d4(b)},
d4(a){var s,r,q,p,o=this,n=o.d
if(n==null)return!1
s=o.au(a)
r=n[s]
q=o.am(r,a)
if(q<0)return!1
p=r.splice(q,1)[0]
if(0===r.length)delete n[s]
o.cd(p)
return!0},
bK(a,b){A.r(this).c.a(b)
if(t.V.a(a[b])!=null)return!1
a[b]=this.be(b)
return!0},
c4(a,b){var s
if(a==null)return!1
s=t.V.a(a[b])
if(s==null)return!1
this.cd(s)
delete a[b]
return!0},
bN(){this.r=this.r+1&1073741823},
be(a){var s,r=this,q=new A.em(A.r(r).c.a(a))
if(r.e==null)r.e=r.f=q
else{s=r.f
s.toString
q.c=s
r.f=s.b=q}++r.a
r.bN()
return q},
cd(a){var s=this,r=a.c,q=a.b
if(r==null)s.e=q
else r.b=q
if(q==null)s.f=r
else q.c=r;--s.a
s.bN()},
au(a){return J.aW(a)&1073741823},
am(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.L(a[r].a,b))return r
return-1},
$imE:1}
A.em.prototype={}
A.aF.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c,q=s.a
if(s.b!==q.r)throw A.i(A.aa(q))
else if(r==null){s.d=null
return!1}else{s.d=s.$ti.i("1?").a(r.a)
s.c=r.b
return!0}},
$iJ:1}
A.ft.prototype={
$2(a,b){this.a.q(0,this.b.a(a),this.c.a(b))},
$S:17}
A.fB.prototype={
$2(a,b){this.a.q(0,this.b.a(a),this.c.a(b))},
$S:17}
A.A.prototype={
gu(a){return new A.aq(a,this.gp(a),A.aO(a).i("aq<A.E>"))},
a_(a,b){return this.j(a,b)},
gK(a){return this.gp(a)===0},
gS(a){return this.gp(a)!==0},
gE(a){if(this.gp(a)===0)throw A.i(A.dG())
return this.j(a,0)},
v(a,b){var s,r
A.aO(a).i("l(A.E)").a(b)
s=this.gp(a)
for(r=0;r<s;++r){if(b.$1(this.j(a,r)))return!0
if(s!==this.gp(a))throw A.i(A.aa(a))}return!1},
X(a,b){var s=A.aO(a)
return new A.u(a,s.i("l(A.E)").a(b),s.i("u<A.E>"))},
cB(a,b){return new A.bL(a,b.i("bL<0>"))},
ae(a,b,c){var s=A.aO(a)
return new A.C(a,s.A(c).i("1(A.E)").a(b),s.i("@<A.E>").A(c).i("C<1,2>"))},
V(a,b,c,d){var s,r,q
d.a(b)
A.aO(a).A(d).i("1(1,A.E)").a(c)
s=this.gp(a)
for(r=b,q=0;q<s;++q){r=c.$2(r,this.j(a,q))
if(s!==this.gp(a))throw A.i(A.aa(a))}return r},
dQ(a){var s,r=A.lm(A.aO(a).i("A.E"))
for(s=0;s<this.gp(a);++s)r.m(0,this.j(a,s))
return r},
m(a,b){var s
A.aO(a).i("A.E").a(b)
s=this.gp(a)
this.sp(a,s+1)
this.q(a,s,b)},
t(a){return A.li(a,"[","]")},
$iw:1,
$id:1,
$iq:1}
A.K.prototype={
a3(a,b){var s,r,q,p=A.r(this)
p.i("~(K.K,K.V)").a(b)
for(s=this.gad(),s=s.gu(s),p=p.i("K.V");s.l();){r=s.gn()
q=this.j(0,r)
b.$2(r,q==null?p.a(q):q)}},
gdF(){return this.gad().ae(0,new A.fC(this),A.r(this).i("U<K.K,K.V>"))},
gp(a){var s=this.gad()
return s.gp(s)},
gK(a){var s=this.gad()
return s.gK(s)},
t(a){return A.lo(this)},
$iB:1}
A.fC.prototype={
$1(a){var s=this.a,r=A.r(s)
r.i("K.K").a(a)
s=s.j(0,a)
if(s==null)s=r.i("K.V").a(s)
return new A.U(a,s,r.i("U<K.K,K.V>"))},
$S(){return A.r(this.a).i("U<K.K,K.V>(K.K)")}}
A.fD.prototype={
$2(a,b){var s,r=this.a
if(!r.a)this.b.a+=", "
r.a=!1
r=this.b
s=A.j(a)
r.a=(r.a+=s)+": "
s=A.j(b)
r.a+=s},
$S:18}
A.c8.prototype={}
A.de.prototype={}
A.b_.prototype={
gK(a){return this.gp(this)===0},
gS(a){return this.gp(this)!==0},
B(a,b){var s
for(s=J.F(A.r(this).i("d<1>").a(b));s.l();)this.m(0,s.gn())},
dM(a){var s,r,q
for(s=A.bf(a,a.r,A.r(a).c),r=s.$ti.c;s.l();){q=s.d
this.bB(0,q==null?r.a(q):q)}},
de(a){var s
for(s=a.gu(a);s.l();)if(!this.h(0,s.gn()))return!1
return!0},
ae(a,b,c){var s=A.r(this)
return new A.b5(this,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("b5<1,2>"))},
t(a){return A.li(this,"{","}")},
ai(a,b){var s
A.r(this).i("l(1)").a(b)
for(s=this.gu(this);s.l();)if(!b.$1(s.gn()))return!1
return!0},
H(a,b){var s,r,q=this.gu(this)
if(!q.l())return""
s=J.o(q.gn())
if(!q.l())return s
if(b.length===0){r=s
do r+=A.j(q.gn())
while(q.l())}else{r=s
do r=r+b+A.j(q.gn())
while(q.l())}return r.charCodeAt(0)==0?r:r},
v(a,b){var s
A.r(this).i("l(1)").a(b)
for(s=this.gu(this);s.l();)if(b.$1(s.gn()))return!0
return!1},
$iw:1,
$id:1,
$ias:1}
A.d6.prototype={}
A.eu.prototype={
m(a,b){this.$ti.c.a(b)
return A.nk()},
bB(a,b){return A.nk()}}
A.cT.prototype={
h(a,b){return this.a.h(0,b)},
gp(a){return this.a.a},
gu(a){var s=this.a
return A.bf(s,s.r,A.r(s).c)}}
A.df.prototype={}
A.ek.prototype={
j(a,b){var s,r=this.b
if(r==null)return this.c.j(0,b)
else if(typeof b!="string")return null
else{s=r[b]
return typeof s=="undefined"?this.d3(b):s}},
gp(a){return this.b==null?this.c.a:this.aU().length},
gK(a){return this.gp(0)===0},
gad(){if(this.b==null){var s=this.c
return new A.aQ(s,A.r(s).i("aQ<1>"))}return new A.el(this)},
a3(a,b){var s,r,q,p,o=this
t.cA.a(b)
if(o.b==null)return o.c.a3(0,b)
s=o.aU()
for(r=0;r<s.length;++r){q=s[r]
p=o.b[q]
if(typeof p=="undefined"){p=A.kB(o.a[q])
o.b[q]=p}b.$2(q,p)
if(s!==o.c)throw A.i(A.aa(o))}},
aU(){var s=t.R.a(this.c)
if(s==null)s=this.c=A.f(Object.keys(this.a),t.s)
return s},
d3(a){var s
if(!Object.prototype.hasOwnProperty.call(this.a,a))return null
s=A.kB(this.a[a])
return this.b[a]=s}}
A.el.prototype={
gp(a){return this.a.gp(0)},
a_(a,b){var s=this.a
if(s.b==null)s=s.gad().a_(0,b)
else{s=s.aU()
if(!(b>=0&&b<s.length))return A.a(s,b)
s=s[b]}return s},
gu(a){var s=this.a
if(s.b==null){s=s.gad()
s=s.gu(s)}else{s=s.aU()
s=new J.bu(s,s.length,A.v(s).i("bu<1>"))}return s}}
A.dy.prototype={}
A.dA.prototype={}
A.cy.prototype={
t(a){var s=A.dD(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+s}}
A.dL.prototype={
t(a){return"Cyclic error in JSON stringify"}}
A.fx.prototype={
ab(a,b){var s=A.rl(a,this.gdD().a)
return s},
Z(a,b){var s=A.qu(a,this.gdE().b,null)
return s},
gdE(){return B.R},
gdD(){return B.Q}}
A.fz.prototype={}
A.fy.prototype={}
A.kl.prototype={
cD(a){var s,r,q,p,o,n,m=a.length
for(s=this.c,r=0,q=0;q<m;++q){p=a.charCodeAt(q)
if(p>92){if(p>=55296){o=p&64512
if(o===55296){n=q+1
n=!(n<m&&(a.charCodeAt(n)&64512)===56320)}else n=!1
if(!n)if(o===56320){o=q-1
o=!(o>=0&&(a.charCodeAt(o)&64512)===55296)}else o=!1
else o=!0
if(o){if(q>r)s.a+=B.a.J(a,r,q)
r=q+1
o=A.a4(92)
s.a+=o
o=A.a4(117)
s.a+=o
o=A.a4(100)
s.a+=o
o=p>>>8&15
o=A.a4(o<10?48+o:87+o)
s.a+=o
o=p>>>4&15
o=A.a4(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a4(o<10?48+o:87+o)
s.a+=o}}continue}if(p<32){if(q>r)s.a+=B.a.J(a,r,q)
r=q+1
o=A.a4(92)
s.a+=o
switch(p){case 8:o=A.a4(98)
s.a+=o
break
case 9:o=A.a4(116)
s.a+=o
break
case 10:o=A.a4(110)
s.a+=o
break
case 12:o=A.a4(102)
s.a+=o
break
case 13:o=A.a4(114)
s.a+=o
break
default:o=A.a4(117)
s.a+=o
o=A.a4(48)
s.a=(s.a+=o)+o
o=p>>>4&15
o=A.a4(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a4(o<10?48+o:87+o)
s.a+=o
break}}else if(p===34||p===92){if(q>r)s.a+=B.a.J(a,r,q)
r=q+1
o=A.a4(92)
s.a+=o
o=A.a4(p)
s.a+=o}}if(r===0)s.a+=a
else if(r<m)s.a+=B.a.J(a,r,m)},
bd(a){var s,r,q,p
for(s=this.a,r=s.length,q=0;q<r;++q){p=s[q]
if(a==null?p==null:a===p)throw A.i(new A.dL(a,null))}B.b.m(s,a)},
b8(a){var s,r,q,p,o=this
if(o.cC(a))return
o.bd(a)
try{s=o.b.$1(a)
if(!o.cC(s)){q=A.mC(a,null,o.gbZ())
throw A.i(q)}q=o.a
if(0>=q.length)return A.a(q,-1)
q.pop()}catch(p){r=A.b3(p)
q=A.mC(a,r,o.gbZ())
throw A.i(q)}},
cC(a){var s,r,q=this
if(typeof a=="number"){if(!isFinite(a))return!1
q.c.a+=B.c.t(a)
return!0}else if(a===!0){q.c.a+="true"
return!0}else if(a===!1){q.c.a+="false"
return!0}else if(a==null){q.c.a+="null"
return!0}else if(typeof a=="string"){s=q.c
s.a+='"'
q.cD(a)
s.a+='"'
return!0}else if(t.j.b(a)){q.bd(a)
q.dT(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return!0}else if(t.f.b(a)){q.bd(a)
r=q.dU(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return r}else return!1},
dT(a){var s,r,q=this.c
q.a+="["
s=J.Y(a)
if(s.gS(a)){this.b8(s.j(a,0))
for(r=1;r<s.gp(a);++r){q.a+=","
this.b8(s.j(a,r))}}q.a+="]"},
dU(a){var s,r,q,p,o,n,m=this,l={}
if(a.gK(a)){m.c.a+="{}"
return!0}s=a.gp(a)*2
r=A.aB(s,null,!1,t.X)
q=l.a=0
l.b=!0
a.a3(0,new A.km(l,r))
if(!l.b)return!1
p=m.c
p.a+="{"
for(o='"';q<s;q+=2,o=',"'){p.a+=o
m.cD(A.h(r[q]))
p.a+='":'
n=q+1
if(!(n<s))return A.a(r,n)
m.b8(r[n])}p.a+="}"
return!0}}
A.km.prototype={
$2(a,b){var s,r
if(typeof a!="string")this.a.b=!1
s=this.b
r=this.a
B.b.q(s,r.a++,a)
B.b.q(s,r.a++,b)},
$S:18}
A.kk.prototype={
gbZ(){var s=this.c.a
return s.charCodeAt(0)==0?s:s}}
A.dB.prototype={
$0(){var s=this
return A.b2(A.bZ("("+s.a+", "+s.b+", "+s.c+", "+s.d+", "+s.e+", "+s.f+", "+s.r+", "+s.w+")",null))},
$S:74}
A.ae.prototype={
ag(a){var s=1000,r=B.d.ak(a,s),q=B.d.a1(a-r,s),p=this.b+r,o=B.d.ak(p,s),n=this.c
return new A.ae(A.p1(this.a+B.d.a1(p-o,s)+q,o,n),o,n)},
cn(a){return A.mx(0,this.b-a.b,this.a-a.a)},
aj(a,b){if(b==null)return!1
return b instanceof A.ae&&this.a===b.a&&this.b===b.b&&this.c===b.c},
gM(a){return A.mG(this.a,this.b,B.i,B.i)},
a7(a){var s=this.a,r=a.a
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
cA(){var s=this
if(s.c)return s
return new A.ae(s.a,s.b,!0)},
t(a){var s=this,r=A.p0(A.ac(s)),q=A.dC(A.aD(s)),p=A.dC(A.aC(s)),o=A.dC(A.pl(s)),n=A.dC(A.pn(s)),m=A.dC(A.po(s)),l=A.mw(A.pm(s)),k=s.b,j=k===0?"":A.mw(k)
k=r+"-"+q
if(s.c)return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j+"Z"
else return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j},
$iaz:1}
A.av.prototype={
aj(a,b){if(b==null)return!1
return b instanceof A.av&&this.a===b.a},
gM(a){return B.d.gM(this.a)},
P(a,b){return B.d.P(this.a,t.w.a(b).a)},
t(a){var s,r,q,p,o,n=this.a,m=B.d.a1(n,36e8),l=n%36e8
if(n<0){m=0-m
n=0-l
s="-"}else{n=l
s=""}r=B.d.a1(n,6e7)
n%=6e7
q=r<10?"0":""
p=B.d.a1(n,1e6)
o=p<10?"0":""
return s+m+":"+q+r+":"+o+p+"."+B.a.b3(B.d.t(n%1e6),6,"0")},
$iaz:1}
A.R.prototype={
gaI(){return A.pk(this)}}
A.ds.prototype={
t(a){var s=this.a
if(s!=null)return"Assertion failed: "+A.dD(s)
return"Assertion failed"}}
A.bb.prototype={}
A.aX.prototype={
gbh(){return"Invalid argument"+(!this.a?"(s)":"")},
gbg(){return""},
t(a){var s=this,r=s.c,q=r==null?"":" ("+r+")",p=s.d,o=p==null?"":": "+p,n=s.gbh()+q+o
if(!s.a)return n
return n+s.gbg()+": "+A.dD(s.gbw())},
gbw(){return this.b},
gaL(){return this.c}}
A.cM.prototype={
gbw(){return A.G(this.b)},
gbh(){return"RangeError"},
gbg(){var s,r=this.e,q=this.f
if(r==null)s=q!=null?": Not less than or equal to "+A.j(q):""
else if(q==null)s=": Not greater than or equal to "+A.j(r)
else if(q>r)s=": Not in inclusive range "+A.j(r)+".."+A.j(q)
else s=q<r?": Valid value range is empty":": Only valid value is "+A.j(r)
return s}}
A.dE.prototype={
gbw(){return A.al(this.b)},
gbh(){return"RangeError"},
gbg(){if(A.al(this.b)<0)return": index must not be negative"
var s=this.f
if(s===0)return": no indices are valid"
return": index should be less than "+s},
gp(a){return this.f}}
A.cU.prototype={
t(a){return"Unsupported operation: "+this.a}}
A.e9.prototype={
t(a){return"UnimplementedError: "+this.a}}
A.c6.prototype={
t(a){return"Bad state: "+this.a}}
A.dz.prototype={
t(a){var s=this.a
if(s==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.dD(s)+"."}}
A.dV.prototype={
t(a){return"Out of Memory"},
gaI(){return null},
$iR:1}
A.cR.prototype={
t(a){return"Stack Overflow"},
gaI(){return null},
$iR:1}
A.k7.prototype={
t(a){return"Exception: "+this.a}}
A.fo.prototype={
t(a){var s=this.a,r=""!==s?"FormatException: "+s:"FormatException",q=this.b
if(typeof q=="string"){if(q.length>78)q=B.a.J(q,0,75)+"..."
return r+"\n"+q}else return r}}
A.d.prototype={
ae(a,b,c){var s=A.r(this)
return A.lp(this,s.A(c).i("1(d.E)").a(b),s.i("d.E"),c)},
X(a,b){var s=A.r(this)
return new A.u(this,s.i("l(d.E)").a(b),s.i("u<d.E>"))},
h(a,b){var s
for(s=this.gu(this);s.l();)if(J.L(s.gn(),b))return!0
return!1},
V(a,b,c,d){var s,r
d.a(b)
A.r(this).A(d).i("1(1,d.E)").a(c)
for(s=this.gu(this),r=b;s.l();)r=c.$2(r,s.gn())
return r},
H(a,b){var s,r,q=this.gu(this)
if(!q.l())return""
s=J.o(q.gn())
if(!q.l())return s
if(b.length===0){r=s
do r+=J.o(q.gn())
while(q.l())}else{r=s
do r=r+b+J.o(q.gn())
while(q.l())}return r.charCodeAt(0)==0?r:r},
v(a,b){var s
A.r(this).i("l(d.E)").a(b)
for(s=this.gu(this);s.l();)if(b.$1(s.gn()))return!0
return!1},
gp(a){var s,r=this.gu(this)
for(s=0;r.l();)++s
return s},
gK(a){return!this.gu(this).l()},
gE(a){var s=this.gu(this)
if(!s.l())throw A.i(A.dG())
return s.gn()},
a_(a,b){var s,r
A.cN(b,"index")
s=this.gu(this)
for(r=b;s.l();){if(r===0)return s.gn();--r}throw A.i(A.fu(b,b-r,this,null,"index"))},
t(a){return A.pc(this,"(",")")}}
A.U.prototype={
t(a){return"MapEntry("+A.j(this.a)+": "+A.j(this.b)+")"}}
A.ag.prototype={
gM(a){return A.k.prototype.gM.call(this,0)},
t(a){return"null"}}
A.k.prototype={$ik:1,
aj(a,b){return this===b},
gM(a){return A.cI(this)},
t(a){return"Instance of '"+A.dX(this)+"'"},
gT(a){return A.t9(this)},
toString(){return this.t(this)}}
A.es.prototype={
t(a){return""},
$iah:1}
A.e6.prototype={
gbt(){var s,r=this.b
if(r==null)r=$.dY.$0()
s=r-this.a
if($.l5()===1000)return s
return B.d.a1(s,1000)},
bG(){var s=this,r=s.b
if(r!=null){s.a=s.a+($.dY.$0()-r)
s.b=null}}}
A.e3.prototype={
gn(){return this.d},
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
$iJ:1}
A.bH.prototype={
gp(a){return this.a.length},
t(a){var s=this.a
return s.charCodeAt(0)==0?s:s},
$iqi:1}
A.fE.prototype={
t(a){return"Promise was rejected with a value of `"+(this.a?"undefined":"null")+"`."}}
A.fs.prototype={
$2(a,b){var s=t.g
this.a.b7(new A.fq(s.a(a)),new A.fr(s.a(b)),t.X)},
$S:49}
A.fq.prototype={
$1(a){var s=this.a
s.call(s,a)
return a},
$S:71}
A.fr.prototype={
$2(a,b){var s,r,q,p
A.b0(a)
t.l.a(b)
s=t.g.a(v.G.Error)
r=A.rW(s,["Dart exception thrown from converted Future. Use the properties 'error' to fetch the boxed error and 'stack' to recover the stack trace."],t.m)
if(t.aX.b(a))A.b2("Attempting to box non-Dart object.")
q={}
q[$.og()]=a
r.error=q
r.stack=b.t(0)
p=this.a
p.call(p,r)
return r},
$S:69}
A.l_.prototype={
$1(a){return this.a.bp(this.b.i("0/?").a(a))},
$S:15}
A.l0.prototype={
$1(a){if(a==null)return this.a.ci(new A.fE(a===undefined))
return this.a.ci(a)},
$S:15}
A.l1.prototype={
$1(a){return B.a.h(A.h(a),this.a)},
$S:0}
A.bD.prototype={}
A.e_.prototype={
t(a){return"\u062a\u0639\u0630\u0631 \u0642\u0631\u0627\u0621\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062d\u0645\u0644\u0629 \u062d\u0627\u0644\u064a\u0627\u064b. \u062d\u0627\u0648\u0644 \u062a\u0627\u0646\u064a \u0628\u0639\u062f \u0634\u0648\u064a\u0629."}}
A.fO.prototype={
$1(a){return t.p.a(a).dy!=null},
$S:1}
A.fP.prototype={
$1(a){var s
t.R.a(a)
if(a==null)s=null
else{s=J.a9(a,new A.fQ(),t.N)
s=A.n(s,s.$ti.i("x.E"))}return s==null?B.h:s},
$S:24}
A.fQ.prototype={
$1(a){return J.o(a)},
$S:5}
A.fN.prototype={
$1(a){t.ck.a(a)
return A.j(a.j(0,"barcode"))+"\x01"+A.j(a.j(0,"name"))},
$S:46}
A.iP.prototype={
$1(a){return B.a.k(t.p.a(a).a).toLowerCase()===this.a},
$S:1}
A.iQ.prototype={
$1(a){return A.z(t.p.a(a).b)===this.a},
$S:1}
A.iR.prototype={
$1(a){return A.z(t.p.a(a).ax)===this.a},
$S:1}
A.iS.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.iT.prototype={
$2(a,b){var s=t.bg
s.a(a)
return B.d.P(s.a(b).b,a.b)},
$S:39}
A.iU.prototype={
$1(a){t.p.a(a)
return a.gO()&&!a.ga8()&&this.a.c>=a.gU()},
$S:1}
A.iV.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.iO.prototype={
$1(a){t.G.a(a)
return a.aJ(a.c*this.a.a)},
$S:8}
A.hy.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.hz.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.hA.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return A.iz(s,a)&&A.aE(s,a.c,a,this.b,this.c,!1)},
$S:1}
A.hB.prototype={
$2(a,b){return A.aN(a)+A.aN(b)},
$S:28}
A.hC.prototype={
$1(a){t.G.a(a)
return a.aJ(a.c*this.a.a)},
$S:8}
A.iN.prototype={
$2$generalAcceptedLines(a,b){var s=this
t.L.a(a)
return A.pG(s.c,s.d,s.b,t.g5.a(b),a,s.a,s.e)},
$1(a){return this.$2$generalAcceptedLines(a,null)},
$S:34}
A.iJ.prototype={
$1(a){var s
t.bz.a(a)
s=this.a.a
return s<=0?a:A.pL(a,!0,s)},
$S:32}
A.iM.prototype={
$1(a){var s=this.b.$1(t.bz.a(a)),r=this.a
if(A.lA(s)>A.lA(r.b))r.b=s},
$S:31}
A.iK.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.iL.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.j8.prototype={
$1(a){var s
if(!a.ga8())s=a.gO()||a.e==="by_spend"
else s=!1
return s},
$S:1}
A.j6.prototype={
$1(a){var s
t.p.a(a)
s=!1
if(this.a.$1(a))if(A.bE(a))s=!(a.fx==null&&a.fr===!1&&a.gac())
return s},
$S:1}
A.j7.prototype={
$1(a){var s,r
t.O.a(a)
if(a.d){s=this.a
r=this.b
s=A.aE(a,s.c,s,null,r,!1)&&B.b.v(this.c,new A.j5(a,r))}else s=!1
return s},
$S:7}
A.j5.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return a.fx!=null?A.lB(s,a,this.b):A.bF(s,a)},
$S:1}
A.iF.prototype={
$1(a){t.p.a(a)
return A.aE(this.a,a.c,a,null,this.b,!1)},
$S:1}
A.j0.prototype={
$1(a){var s
t.O.a(a)
if(this.a.h(0,A.mT(a))){s=this.b
s=!A.bF(a,s)&&A.aE(a,s.c,s,null,this.c,!1)}else s=!1
return s},
$S:7}
A.iW.prototype={
$2(a,b){var s,r
A.aN(a)
t.E.a(b)
s=A.lw(b)
r=b.b
return a+s*(r>0?r:1)},
$S:30}
A.iA.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iB.prototype={
$1(a){return A.dm(this.a,A.h(a))},
$S:0}
A.iC.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.j9.prototype={
$2(a,b){return A.aN(a)+t.O.a(b).gby()},
$S:12}
A.ja.prototype={
$1(a){return A.iz(this.a,t.p.a(a))},
$S:1}
A.im.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.io.prototype={
$1(a){return A.iz(this.a,t.p.a(a))},
$S:1}
A.ij.prototype={
$2(a,b){var s
A.al(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.ik.prototype={
$2(a,b){var s=t.E
s.a(a)
return B.c.P(A.lw(s.a(b)),A.lw(a))},
$S:35}
A.il.prototype={
$1(a){t.G.a(a)
return a.aJ(a.c*this.a)},
$S:8}
A.ho.prototype={
$0(){var s,r=this,q=$.hh
$.hh=r.a
try{s=A.pF(r.e,r.f,r.c,r.d,r.b,r.r)
return s}finally{$.hh=q}},
$S:36}
A.hp.prototype={
$0(){return A.f([],t.n)},
$S:37}
A.hq.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.hr.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gU(),a.gU())},
$S:6}
A.hs.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.ht.prototype={
$2(a,b){var s,r=t.p
r.a(a)
r.a(b)
s=B.c.P(b.gU(),a.gU())
return s!==0?s:A.mS(a,b)},
$S:6}
A.hu.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.hv.prototype={
$1(a){t.G.a(a)
return a.aJ(a.c*this.a.a)},
$S:8}
A.hw.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.d.P(s.a(b).d,a.d)},
$S:6}
A.hx.prototype={
$1(a){t.G.a(a)
return a.aJ(a.c*this.a.a)},
$S:8}
A.hl.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hm.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hn.prototype={
$1(a){return!B.B.h(0,A.h(a))},
$S:0}
A.hi.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hj.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hk.prototype={
$1(a){A.h(a)
return(a==="\u0627\u0643\u0633"||a==="axe")&&!B.a.h(a,"\u0643\u0633\u0628")},
$S:0}
A.iD.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.iE.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.hc.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.hd.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.he.prototype={
$1(a){return A.dm(this.a,A.h(a))},
$S:0}
A.iG.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iH.prototype={
$1(a){return A.dm(this.a,A.h(a))},
$S:0}
A.iI.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.ip.prototype={
$1(a){return t.p.a(a).gac()},
$S:1}
A.iq.prototype={
$0(){return this.a.a},
$S:26}
A.ir.prototype={
$1(a){t.W.a(a)
return B.a.k(a.b)===B.b.gaP(this.a)&&A.le(a.a,this.b.a,!1,null)},
$S:40}
A.is.prototype={
$1(a){var s,r
A.h(a)
s=this.a
s=s==null?null:s.a
if(s==null)s=this.b.a
r=B.a.D(a,"name:")?B.a.I(a,5):null
if(r==null)r=this.c.j(0,a)
return A.oT(s,r==null?"":r)},
$S:0}
A.iv.prototype={
$1(a){var s=B.a.D(a,"name:")?B.a.I(a,5):null,r=s==null,q=r?this.a.j(0,a):s
if(q==null)q=""
return new A.P(q,0,1,!0,r?a:"",null,0,0,"","","")},
$S:41}
A.iw.prototype={
$1(a){return this.a.aD(a,new A.ix(this.b,a,this.c))},
$S:42}
A.ix.prototype={
$0(){var s,r,q,p,o,n=this.a.j(0,this.b)
if(n==null)return B.k
s=n.e.length!==0?n.br(""):n
r=A.H(t.N)
for(q=this.c,p=0;p<q.length;++p)if(A.bF(s,q[p])){if(!(p<q.length))return A.a(q,p)
o=q[p].a
r.m(0,o.length!==0?o:"rule_"+p)}return r},
$S:43}
A.iu.prototype={
$2(a,b){var s,r,q,p,o,n=a.ah(!0)
for(s=this.a,r=J.F(s.a),q=this.b;r.l();){p=r.gn()
o=p.c
if(A.aE(n,o,p,q,s.a,!0)&&!A.aE(b,o,p,q,s.a,!0))return!0}return!1},
$S:44}
A.it.prototype={
$1(a){return A.bF(this.a,t.p.a(a))},
$S:1}
A.j2.prototype={
$1(a){return B.a.k(t.p.a(a).a)===this.a},
$S:1}
A.j3.prototype={
$1(a){var s
t.p.a(a)
if(!A.bF(this.a,a)){s=this.b
s=s.length!==0&&B.b.v(a.Q,new A.j1(s))}else s=!0
return s},
$S:1}
A.j1.prototype={
$1(a){return A.tb(this.a,A.h(a))},
$S:0}
A.ih.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.ii.prototype={
$1(a){return B.a.h(" "+this.a+" "," "+A.h(a)+" ")},
$S:0}
A.iX.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.iZ.prototype={
$1(a){return B.b.v(this.a,new A.j_(A.h(a)))},
$S:0}
A.j_.prototype={
$1(a){return B.a.h(" "+A.h(a)+" "," "+this.a+" ")},
$S:0}
A.iY.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.i9.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hE.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(a.gO()||a.e==="by_spend")if(A.lv(a)){s=a.fx!=null?r.d:null
s=A.aE(r.b,a.c,a,r.c,s,!1)}return s},
$S:1}
A.hF.prototype={
$1(a){return A.dm(this.a,A.h(a))},
$S:0}
A.hG.prototype={
$1(a){return A.z(A.h(a))===A.z(this.a.a)},
$S:0}
A.hN.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(!a.ga8())if(a.gO()||a.e==="by_spend")if(a.fx!=null)s=A.lB(r.b,a,r.c)
else s=a.gap()>0&&A.bE(a)&&!A.lt(r.b,a)
return s},
$S:1}
A.hO.prototype={
$1(a){return A.z(A.h(a))===this.a},
$S:0}
A.hP.prototype={
$1(a){return A.dm(this.a,A.h(a))},
$S:0}
A.hQ.prototype={
$1(a){A.h(a)
return this.a.h(0,a)||B.a.h(this.b,a)},
$S:0}
A.hR.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(a,"\u0643\u0644\u0648\u0633")},
$S:0}
A.hS.prototype={
$1(a){A.h(a)
return B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"nescafe gold")},
$S:0}
A.hT.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.j.h(0,a)},
$S:0}
A.hU.prototype={
$1(a){return!B.C.h(0,A.h(a))},
$S:0}
A.hH.prototype={
$1(a){return this.a.a.h(0,A.h(a))},
$S:0}
A.hI.prototype={
$1(a){return B.b.h(this.a,A.h(a))},
$S:0}
A.hJ.prototype={
$1(a){var s=A.z(A.h(a))
return this.a.h(0,s)||B.a.h(this.b,s)},
$S:0}
A.hK.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.hL.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.hM.prototype={
$1(a){var s
A.h(a)
s=this.a
if(B.b.h(s,a)||B.a.h(this.b,a))return!0
return B.b.v(s,new A.hD(a,this.c))},
$S:0}
A.hD.prototype={
$1(a){return A.pC(A.h(a),this.a,this.b)},
$S:0}
A.ib.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.j.h(0,a)},
$S:0}
A.ic.prototype={
$1(a){return!B.C.h(0,A.h(a))},
$S:0}
A.hW.prototype={
$1(a){return A.j(a.L(1))+" "+A.j(a.L(2))},
$S:3}
A.hX.prototype={
$1(a){return A.j(a.L(1))+" "+A.j(a.L(2))},
$S:3}
A.hY.prototype={
$1(a){return A.j(a.L(1))+"\u062f\u0631\u0647"+A.j(a.L(2))},
$S:3}
A.i1.prototype={
$1(a){return A.j(a.L(1))+"\u0627\u0643\u0633 "+A.j(a.L(2))},
$S:3}
A.i2.prototype={
$1(a){return A.j(a.L(1))+A.j(a.L(2))+" \u0627\u0643\u0633"+A.j(a.L(3))},
$S:3}
A.i3.prototype={
$1(a){return A.j(a.L(1))+"\u0627\u0643\u0633 "+A.j(a.L(2))},
$S:3}
A.i4.prototype={
$1(a){return A.j(a.L(1))+"\u0631\u0632 "+A.j(a.L(2))},
$S:3}
A.i5.prototype={
$1(a){return"\u0631\u0632"},
$S:3}
A.i6.prototype={
$1(a){return A.j(a.L(1))+"\u0633\u0628\u064a\u062f "+A.j(a.L(2))},
$S:3}
A.i7.prototype={
$1(a){return A.j(a.L(1))+" \u0643\u062c\u0645"},
$S:3}
A.i8.prototype={
$1(a){return A.j(a.L(1))+" \u062c\u0645"},
$S:3}
A.hZ.prototype={
$1(a){return A.j(a.L(1))+" \u0645\u0644"},
$S:3}
A.i_.prototype={
$1(a){return A.j(a.L(1))+" \u0644\u062a\u0631"},
$S:3}
A.i0.prototype={
$1(a){return A.j(a.L(1))+" \u0627\u0633\u0628\u0631\u0627\u064a"},
$S:3}
A.hg.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.j.h(0,a)},
$S:0}
A.j4.prototype={
$2(a,b){A.aN(a)
t.G.a(b)
return a+b.d*b.c},
$S:25}
A.iy.prototype={
$1(a){return A.al(a)>1},
$S:14}
A.ie.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.ig.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.I.prototype={}
A.cJ.prototype={
cP(){this.b=!1
this.a.aw(0)},
d1(a,b,c){var s,r,q,p,o
t.L.a(b)
t.gP.a(c)
s=this.a.aD(a,new A.fV())
for(r=J.a7(s),q=r.gu(s);q.l();){p=q.gn()
if(p.cG(b)){++this.c
r=A.n(p.b,t.E)
return r}}++this.d
o=c.$0()
q=A.n(b,t.p)
p=A.n(o,t.E)
r.m(s,new A.bP(q,p))
return o}}
A.fW.prototype={
$0(){var s=this.a.$0(),r=t.fO.a(this.b.gcO()),q=s.$ti,p=$.N,o=new A.a5(p,q)
if(p!==B.e)r=p.b4(r,t.z)
s.aS(new A.bd(o,8,r,null,q.i("bd<1,1>")))
return o},
$S(){return this.c.i("ao<0>()")}}
A.fV.prototype={
$0(){return A.f([],t.fs)},
$S:48}
A.bP.prototype={
cG(a){var s,r,q
t.L.a(a)
s=J.Y(a)
r=this.a
if(s.gp(a)!==r.length)return!1
for(q=0;q<r.length;++q)if(r[q]!==s.j(a,q))return!1
return!0}}
A.jf.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.fn.a(a)
s=a.a+1
r=a.b
q=r.a
q=q.length!==0?q:"rule_"+s
if(r.gW()>0)p=" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.C(r.gW())+" \u062c.\u0645]"
else{o=r.ay
p=o>0?" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.C(o)+" \u062c.\u0645]":""}if(r.gO()){n=r.gU()>0?B.c.C(r.gU()):B.c.C(r.f)
o=r.w
m=o>0?" (\u0633\u0645\u0627\u062d\u064a\u0629 \u062e\u0635\u0645 "+B.c.C(o)+" \u062c.\u0645\u060c \u0623\u064a \u062a\u0642\u0628\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0635\u0627\u0641\u064a\u0629 "+n+" \u062c.\u0645 \u0623\u0648 \u0623\u0643\u062b\u0631)":""
if(r.ga8()&&r.y.length!==0)l="\u0634\u0631\u0627\u0621 \u0628\u0642\u064a\u0645\u0629 \u0625\u062c\u0645\u0627\u0644\u064a\u0629 ("+n+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u062a\u0634\u0645\u0644 \u0645\u0646\u062a\u062c\u0627\u062a ("+B.b.H(r.y," \u0648 ")+") \u0645\u0639\u0627\u064b \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+r.c+"]"
else{if(r.gdH()){o=r.r
o=o!=null&&o>r.f}else o=!1
k=""+n
j=r.c
if(o){o=r.r
o.toString
l="\u0625\u0646\u0641\u0627\u0642 \u0641\u064a \u0627\u0644\u0646\u0637\u0627\u0642 \u0645\u0646 ("+k+" \u062c.\u0645"+m+") \u062d\u062a\u0649 ("+B.c.C(o)+" \u062c.\u0645) \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}else l="\u0625\u0646\u0641\u0627\u0642 \u0628\u0642\u064a\u0645\u0629 ("+k+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}}else l="\u0634\u0631\u0627\u0621 ("+r.d+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 ["+r.c+"]"
return""+s+'. [\u0645\u0639\u0631\u0641 ID: "'+q+'"] "'+r.b+'" \u2794 \u0627\u0644\u0634\u0631\u0637: '+l+" \u2794 \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629: ["+r.ax+p+"] (\u0646\u0648\u0639: "+r.at+")"},
$S:99}
A.jg.prototype={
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
A.jh.prototype={
$1(a){var s,r,q,p,o,n,m="branchCode",l="receiptPattern",k="headerKeywords"
t.dj.a(a)
s=a.gbz()
r=a.F(m).length!==0?'\u0643\u0648\u062f: "'+a.F(m)+'", ':""
q=a.F("city").length!==0?'\u0627\u0644\u0645\u062f\u064a\u0646\u0629: "'+a.F("city")+'", ':""
p=a.F("address").length!==0?'\u0627\u0644\u0639\u0646\u0648\u0627\u0646: "'+a.F("address")+'", ':""
if(s!=null)o=s.F("storeId").length!==0||s.F(l).length!==0||A.b1(s.a.j(0,k)).length!==0
else o=!1
n=o?'Store ID: "'+s.F("storeId")+'", \u0646\u0633\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f: "'+s.F(l)+'", \u0646\u0633\u0642 \u0627\u0644\u0640 POS: "'+s.F("posNumberPattern")+'", \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0636\u0631\u064a\u0628\u064a: "'+s.F("taxNumber")+'", \u0627\u0644\u0647\u0627\u062a\u0641: "'+s.F("hotline")+'", \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0631\u0623\u0633: '+B.b.H(A.b1(s.a.j(0,k)),"/"):""
return'  * \u0641\u0631\u0639 "'+a.F("branchName")+'" ('+a.F("retailChainName")+"): ["+r+q+p+n+"]"},
$S:50}
A.ji.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jj.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.P.prototype={
gan(){return new A.bn(this.d2(),t.el)},
d2(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k
return function $async$gan(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:k=s.f
if(k==null)k=s.b
k=A.ln([k,s.b],t.i)
k=A.bf(k,k.r,k.$ti.c)
o=k.$ti.c
case 3:if(!k.l()){r=4
break}n=k.d
if(n==null)n=o.a(n)
if(n<=0){r=3
break}m=B.c.cz(n,2).split(".")
n=m.length
if(0>=n){A.a(m,0)
r=1
break}l=m[0]
if(1>=n){A.a(m,1)
r=1
break}r=5
return a.b=new A.aU(l,m[1]),1
case 5:r=3
break
case 4:case 1:return 0
case 2:return a.c=p.at(-1),3}}}},
gbF(){var s,r,q,p,o,n,m,l=B.a.k(this.e),k=$.o_().G(l)
if(k==null){s=$.o0()
return s.b.test(l)?this.c9(l):null}s=k.b
if(1>=s.length)return A.a(s,1)
r=s[1]
r.toString
for(q=this.gan(),p=q.$ti,q=new A.aH(q.a(),p.i("aH<1>")),p=p.c;q.l();){o=q.b
if(o==null)o=p.a(o)
n=o.a
m=o.b
if(2>=s.length)return A.a(s,2)
if(s[2]===m&&B.a.a6(r,n))return B.a.J(r,0,r.length-n.length)}return null},
c9(a){var s,r,q,p,o
for(s=this.gan(),r=s.$ti,s=new A.aH(s.a(),r.i("aH<1>")),r=r.c,q=a.length;s.l();){p=s.b
if(p==null)p=r.a(p)
o=p.a
if(p.b==="00"&&q>o.length&&B.a.a6(a,o))return B.a.J(a,0,q-o.length)}return null},
gcu(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=null,c=$.nZ().G(B.a.k(A.bv(e.a)))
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
n=A.dv(q)
m=n+2>17
if(o!=null){if(m){if(!e.gan().h(0,new A.aU(p,o)))l=o==="00"&&A.t4(p)>=e.b
else l=!0
return l?new A.bg(q,""):d}for(s=e.gan(),r=s.$ti,s=new A.aH(s.a(),r.i("aH<1>")),r=r.c,k=p.length;s.l();){j=s.b
if(j==null)j=r.a(j)
i=j.a
if(o===j.b&&k>i.length&&B.a.a6(p,i))return new A.bg(q,B.a.J(p,0,k-i.length))}return d}if(m)return e.gan().h(0,new A.aU(p,"00"))?new A.bg(q,""):d
s=p.length
if(s>=4){h=e.c9(p)
if(h!=null)return new A.bg(q,h)}g=17-n-1
if(g>=2&&s>g){f=B.a.I(p,g)
if(e.gan().v(0,new A.fn(f)))return new A.bg(q,B.a.J(p,0,g))}return d},
gaX(){var s=this.b,r=this.c,q=s*r
if(q>0)return q
r=r>0?r:1
if(!(s>0)){q=this.f
s=q==null?0:q}return s*r},
gby(){var s,r,q,p,o=this,n=o.c
n=n>0?n:1
s=o.gaX()
r=o.r
if(r<=0)return s
q=o.f
if(q!=null){p=o.b
p=q>p&&Math.abs(p+r-q)<1.5}else p=!1
if(p)return s
p=o.b
if(r>=p&&r<s)return B.c.av(s-r,0,1/0)
if(r<p)return B.c.av((p-r)*n,0,1/0)
return s},
aH(){var s,r,q,p=this,o=A.S(t.N,t.z)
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
aA(a,b,c,d,e,f){var s=this,r=e==null?s.a:e,q=d==null?s.d:d,p=a==null?s.e:a,o=c==null?s.x:c,n=b==null?s.y:b,m=f==null?s.z:f
return new A.P(r,s.b,s.c,q,p,s.f,s.r,s.w,o,n,m)},
br(a){var s=null
return this.aA(s,s,s,s,a,s)},
dt(a,b,c,d){return this.aA(a,b,c,null,d,null)},
ah(a){var s=null
return this.aA(s,s,s,a,s,s)},
dm(a,b){var s=null
return this.aA(s,s,s,a,b,s)},
dv(a,b,c,d,e){return this.aA(a,null,b,c,d,e)},
ds(a,b,c,d){return this.aA(a,b,c,d,null,null)},
gaL(){return this.a},
gbn(){return this.e}}
A.fn.prototype={
$1(a){return B.a.D(t.fz.a(a).a,this.a)},
$S:51}
A.bY.prototype={
aH(){var s=this,r=J.a9(s.f,new A.eJ(),t.o)
r=A.n(r,r.$ti.i("x.E"))
return A.ap(["isValid",s.a,"receiptNumber",s.b,"targetCompanyTotal",s.c,"receiptDate",s.d,"receiptTime",s.e,"extractedProducts",r,"storeChainDetected",s.r,"branchDetected",s.w,"isBranchMatched",s.x,"message",s.y,"unfulfilledConditions",s.z,"durationMs",s.Q,"durationSeconds",s.as,"kpiRating",s.at,"kpiColorHex",s.ax,"chancesEarned",s.ay,"matchedRuleId",s.ch,"matchedRuleIds",s.CW,"matchedRuleTitle",s.cx,"matchedRewardValue",s.cy,"matchedRewardAmount",s.db,"matchedRewardType",s.dx,"isHandwritten",s.dy,"isThermalPosReceipt",s.fr,"isTampered",s.fx,"isScreenCapture",s.fy,"fraudRiskScore",s.go,"fraudReasons",s.id,"storeId",s.k1,"posNumber",s.k2,"taxNumber",s.k3,"commercialReg",s.k4,"hotline",s.ok,"branchAddress",s.p1,"pipelineTierUsed",s.p2,"aiDurationMs",s.p3,"dartDurationMs",s.p4],t.N,t.z)},
N(a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=this
t.b6.a(b1)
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
g=!s?A.mc(r):a4.at
s=!s?A.mb(r):a4.ax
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
return A.ma(a2,a4.p1,l,f,a4.k4,a3,h,r,n,a4.id,a4.go,a4.ok,k,a4.dy,a4.fy,a4.fx,a4.fr,q,s,g,a,a0,b,e,d,c,j,a1,a4.k2,o,a4.b,a4.e,m,a4.k1,p,a4.k3,i)},
cl(a,b,c,d){var s=null
return this.N(s,s,a,s,s,s,s,s,b,s,s,s,s,s,s,c,s,s,s,s,d)},
az(a){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dA(a,b,c,d,e,f){var s=null
return this.N(s,s,s,s,s,s,s,s,s,a,s,b,c,d,e,s,s,s,s,f,s)},
dz(a,b,c,d,e){var s=null
return this.N(s,s,a,s,s,s,b,s,c,s,s,s,s,s,s,s,s,s,s,d,e)},
dk(a,b){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,b,s)},
bs(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s)},
dg(a){var s=null
return this.N(s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dj(a,b){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,b,s,s,s,s,s)},
dw(a,b,c,d,e){var s=null
return this.N(s,a,s,s,s,s,s,b,c,s,s,s,s,s,s,d,s,s,e,s,s)},
dq(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,c,s,s)},
ck(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,c)},
di(a,b){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dl(a,b){var s=null
return this.N(s,s,s,s,s,s,s,a,b,s,s,s,s,s,s,s,s,s,s,s,s)},
df(a){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dr(a,b,c){var s=null
return this.N(s,s,s,s,s,s,s,s,a,s,s,s,s,s,s,b,s,s,s,s,c)},
dC(a,b,c,d,e,f,g,h){var s=null
return this.N(s,s,s,s,s,s,s,s,a,b,c,d,e,s,f,g,s,s,s,s,h)},
dB(a,b,c,d,e,f,g,h){var s=null
return this.N(a,s,s,b,c,d,s,e,f,s,s,s,s,s,s,g,h,s,s,s,s)},
cm(a,b,c,d,e,f,g){var s=null
return this.N(a,s,s,b,c,d,s,s,e,s,s,s,s,s,s,f,g,s,s,s,s)},
dh(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s)},
du(a,b,c,d,e){var s=null
return this.N(a,s,s,b,c,d,s,s,s,s,s,s,s,s,s,s,e,s,s,s,s)},
dn(a,b){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s,s,b)}}
A.eB.prototype={
$1(a){return A.fm(A.a_(t.f.a(a),t.N,t.z),this.b,this.a)},
$S:52}
A.eC.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.eD.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eE.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.eF.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eG.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u064a\u062f\u0648\u064a\u0627\u064b")||B.a.h(a,"\u062e\u0637 \u0627\u0644\u064a\u062f")},
$S:0}
A.eH.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.eI.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eJ.prototype={
$1(a){return t.O.a(a).aH()},
$S:53}
A.jo.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a")||B.a.h(a,"\u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629")||B.a.h(a,"\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629")},
$S:0}
A.jp.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jq.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jB.prototype={
$1(a){var s,r
t.O.a(a)
s=a.a.toLowerCase()
if(B.a.h(s,"\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643")||B.a.h(s,"\u0645\u0627\u0644\u062a\u0649 \u0628\u0627\u0643"))r=B.a.h(s,"\u0634\u0648\u0643\u0648\u0644")||B.a.h(s,"\u0634\u0643\u0648\u0644")||B.a.h(s,"choc")
else r=!1
if(r&&a.d&&!this.a.h(0,B.a.k(a.e)))if(!B.b.v(B.a_,new A.jm(s)))return a.ah(!1)
return a},
$S:9}
A.jm.prototype={
$1(a){return B.a.h(this.a,A.h(a))},
$S:0}
A.jI.prototype={
$1(a){var s
t.O.a(a)
s=a.a.toLowerCase()
if((B.a.h(s,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(s,"clorox"))&&a.d)return a.ah(!1)
return a},
$S:9}
A.jJ.prototype={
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
if(n||m||l)return a.ah(!1)
if(o)return a.ah(!0)
return a},
$S:9}
A.jK.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.jL.prototype={
$0(){var s,r,q,p=this.a.c,o=A.f([],t.s)
for(p=this.b,s=p.length,r=0;r<p.length;p.length===s||(0,A.y)(p),++r){q=p[r]
if(B.a.k(q.b).length!==0)o.push(q.a)}p=A.mq(o)
return p},
$S:55}
A.jM.prototype={
$1(a){return t.E.a(a).a.gO()},
$S:56}
A.jN.prototype={
$2(a,b){var s
A.al(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.jO.prototype={
$2(a,b){var s
A.al(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.jr.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.js.prototype={
$2(a,b){return A.al(a)+A.cK(t.O.a(b))},
$S:57}
A.jt.prototype={
$1(a){var s,r,q,p,o
t.O.a(a)
s=B.a.k(a.e)
if(s.length!==0){r=A.mR(s,this.a.a)
if(r==null)return a
return a.dm(!0,A.pM(a.a,r))}if(!a.d){q=this.c
p=q.b
if(p===q){o=q.c.$0()
if(q.b!==q)A.b2(new A.cz("Local '' has been assigned during initialization."))
q.b=o
q=o}else q=p
q=A.f1(a.a,this.b,!1,!1,q).length!==0}else q=!1
if(q)return a.ah(!0)
return a},
$S:9}
A.ju.prototype={
$1(a){return t.O.a(a).d},
$S:7}
A.jv.prototype={
$2(a,b){A.aN(a)
t.O.a(b)
return a+b.b*b.c},
$S:12}
A.jn.prototype={
$0(){var s,r,q=this,p=q.b
if(p.length===0)p=null
else{s=q.c
r=A.mZ(A.mY(A.n1(q.a.b.b),p),s)
p=r==null?A.mZ(A.mY(A.n2(q.d),p),s):r}return p},
$S:58}
A.jw.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jx.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jy.prototype={
$1(a){return B.a.k(A.h(a)).toLowerCase()},
$S:2}
A.jz.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jA.prototype={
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
A.jC.prototype={
$1(a){var s,r=A.h(a).toLowerCase(),q=!0
if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629"))if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0647 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647")){if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636"))if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647 \u0628\u0627\u0644\u0639\u0631\u0636"))s=B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")&&!B.a.h(r,"\u0623\u0642\u0644 \u0645\u0646")||B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f")
else s=q
else s=q
q=s}return!q},
$S:0}
A.jD.prototype={
$1(a){return t.p.a(a).gO()},
$S:1}
A.jE.prototype={
$1(a){return t.p.a(a).gU()},
$S:59}
A.jF.prototype={
$2(a,b){var s
A.aN(a)
A.aN(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:28}
A.jG.prototype={
$1(a){return t.E.a(a).e},
$S:60}
A.jH.prototype={
$2(a,b){return A.aN(a)+t.E.a(b).d},
$S:30}
A.jQ.prototype={
$1(a){return a===B.c.aE(a)?B.d.t(B.c.C(a)):B.c.cz(a,2)},
$S:61}
A.jP.prototype={
$1(a){var s
A.h(a)
if(!(B.a.h(a,"\u0634\u0631\u0637 \u0639\u0631\u0636")||B.a.h(a,"\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0633\u062a\u0648\u0641\u0649")||B.a.h(a,"\u0642\u0637\u0639\u0629 \u0641\u0642\u0637")||B.a.h(a,"\u0642\u0637\u0639\u062a\u064a\u0646")||B.a.h(a,"\u0634\u0631\u0627\u0621 2")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")))s=!(this.a&&A.q7(a))
else s=!1
return s},
$S:0}
A.jk.prototype={
$2(a,b){A.aN(a)
t.O.a(b)
return a+b.b*b.c},
$S:12}
A.jl.prototype={
$1(a){t.O.a(a)
return a.b>0&&a.c>0},
$S:7}
A.cp.prototype={}
A.eN.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.eO.prototype={
$0(){var s=this.a.as,r=this.b
if(!(r<s.length))return A.a(s,r)
return new A.au(B.a.k(s[r]),this.c)},
$S:62}
A.au.prototype={
gaL(){return this.a},
gbn(){return this.b}}
A.bw.prototype={}
A.f0.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fe.prototype={
$1(a){var s=t.e.a(a).b
if(0>=s.length)return A.a(s,0)
s=s[0]
s.toString
return B.a.D(s,this.a)},
$S:63}
A.eV.prototype={
$1(a){var s
A.h(a)
if(a!==this.a){s=this.b
s=A.ff(s,a)||A.fk(s,a)}else s=!1
return s},
$S:0}
A.eY.prototype={
$1(a){var s
A.h(a)
s=$.a0()
return!s.b.test(a)},
$S:0}
A.eZ.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.a(s,r)
return a===s[r]},
$S:0}
A.f_.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a0()
r=!s.b.test(a)&&B.a.D(a,r)}else r=!1
return r},
$S:0}
A.eW.prototype={
$1(a){var s
A.h(a)
s=$.a0()
return!s.b.test(a)},
$S:0}
A.fd.prototype={
$2(a,b){var s,r,q
t.h.a(a)
for(s=0;s<a.length;++s){r=!1
if(s!==b){q=a[s]
if(q.length>=3){r=$.a0()
r=!r.b.test(q)}}if(r)return!0}return!1},
$S:64}
A.f9.prototype={
$1(a){var s
A.h(a)
s=$.a0()
return!s.b.test(a)},
$S:0}
A.fa.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.a(s,r)
return a===s[r]},
$S:0}
A.fc.prototype={
$1(a){var s
if(a.length>=5){s=$.a0()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fb.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a0()
r=!s.b.test(a)&&B.a.D(a,r)}else r=!1
return r},
$S:0}
A.eX.prototype={
$1(a){var s
if(this.a)s=a==="\u0642\u0637\u0639\u0647"||a==="\u0642\u0637\u0639"
else s=a==="\u0642"
return s},
$S:0}
A.fg.prototype={
$1(a){return B.a.a6(A.h(a),"#")},
$S:0}
A.fh.prototype={
$1(a){var s
A.h(a)
if(a.length>=3){s=$.a0()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fi.prototype={
$1(a){return a===this.a},
$S:0}
A.f8.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.Q.a(a)
s=A.H(t.N)
for(r=this.a,q=r.length,p=!this.b,o=0;o<r.length;r.length===q||(0,A.y)(r),++o){n=r[o]
m=B.a.k(n.b)
l=n.a
k=B.a.k(l)
if(k.length===0)continue
j=m.length===0
if(j&&p)continue
if(a.$1(l))s.m(0,!j?m:"name:"+k)}r=A.n(s,s.$ti.c)
B.b.al(r)
return r},
$S:83}
A.f2.prototype={
$1(a){return A.le(this.a,a,!1,this.b)},
$S:0}
A.f3.prototype={
$1(a){return A.le(this.a,a,!0,this.b)},
$S:0}
A.f4.prototype={
$1(a){return A.oO(this.a,a)},
$S:0}
A.f5.prototype={
$1(a){return A.oN(this.a,a)},
$S:0}
A.f6.prototype={
$1(a){return A.oU(this.a,a)},
$S:0}
A.f7.prototype={
$1(a){return A.oS(this.a,a)},
$S:0}
A.fl.prototype={}
A.kA.prototype={
$1(a){A.al(a)
return!$.co().h(0,a)},
$S:14}
A.l3.prototype={
$1(a){var s=a.b
if(1>=s.length)return A.a(s,1)
s=s[1]
s.toString
return s},
$S:3}
A.kL.prototype={
$1(a){var s,r,q
for(s=this.a,r=s.length,q=0;q<r;++q)if(s[q]!==q<a)return!1
return!0},
$S:14}
A.kM.prototype={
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
n=new A.kN(o,c6,c7,c8,c9,d0,d1)
m=c7===0
if(m&&r>3){l=A.ns(s)
k=A.ns(c6.e)
if(l!=null&&k!=null&&l.length===k.length){j=A.dk(l,k,!1)
if(j<=1){r=j===0
n.$6$isOwn$lineWords$nameWords$sameButVowels(0,r?0:j+0.25,!0,3,3,r)}}}if(A.dh(q)){for(s=c6.e,r=o.length,m=q+"#",i=c6.f.b,h=c7>=2,g=q.length,f=g>=2,e=c6.r>=16,++g,d=0;d<s.length;++d){if(!(d<r))return A.a(o,d)
if(o[d])continue
c=s[d]
if(c===q||c===m)n.$3$sameButVowels(d,0,!0)
else if(p&&i&&h&&f&&e&&c.length===g&&!B.a.a6(c,"#")&&B.a.D(c,q))n.$2(d,0.5)}return}if(!p){r=c7+1
if(!(r<s.length))return A.a(s,r)
r=A.dh(s[r])}else r=!0
if(r)b=null
else{r=c7+1
if(!(r<s.length))return A.a(s,r)
b=s[r]}for(r=c6.e,i=b!=null,h=c7>0,g=q.length,f=g>4,e=o.length,c=c6.w,a=c6.x,a0=c9>=1,a1=d0>=2,a2=c6.r,a3=a2>=16,a4=c6.y,a5=g===3,a6=g===1,a7=c9>=2,a2=a2>=17,a8=g>=6,a9=c7+2,d=0;d<r.length;++d){if(!(d<e))return A.a(o,d)
if(o[d]||A.dh(r[d]))continue
b0=!1
if(m)if(d!==0)b0=!(c&&d===1)
if(b0)continue
if(!(d<r.length))return A.a(r,d)
b1=r[d]
b0=b1.length
b2=b0>=3&&!a.h(0,b1)
b3=q===b1
if(b3)n.$4$isOwn$sameButVowels(d,0,b2,!0)
else{l=f&&B.a.D(q,"\u0627\u0644")?B.a.I(q,2):q
k=b0>4&&B.a.D(b1,"\u0627\u0644")?B.a.I(b1,2):b1
b4=A.dk(l,k,!1)
b5=l.length
b6=k.length
b7=b5<b6
b8=b7?b5:b6
if(b8<=3)b8=0
else if(b8===4)b8=0.5
else if(b8<=7)b8=1
else b8=b8<=9?1.5:2
if(b4<=b8)n.$4$isOwn$sameButVowels(d,b4,b2,l===k||A.np(l)===A.np(k))
if(p&&a0&&a1&&a3&&b0>3&&a4.$1(d)){if(0>=g)return A.a(q,0)
b9=q.charCodeAt(0)
if(a6&&d1&&!B.aO.h(0,b1)&&B.a.D(b1,q)&&!$.co().h(0,b9))n.$2(d,0.5)
if(a5){if(0>=b0)return A.a(b1,0)
b8=b9!==b1.charCodeAt(0)&&!$.co().h(0,b9)&&B.a.J(b1,1,3)===B.a.I(q,1)}else b8=!1
if(b8)n.$2(d,1)}b8=!1
if(p)if(a7)b6=(b5===2||b5===3)&&a2&&b6>b5&&B.a.D(k,B.a.J(l,0,b5-1))&&!B.a.D(k,l)
else b6=b8
else b6=b8
if(b6)n.$2(d,1)
if(h&&b7)if(b5>=3){c0=A.dk(l,k,!0)
if(b5>=6)b6=1
else b6=b5===5?0.5:0
if(c0<=b6){b5=b2&&b5>=4
n.$3$isOwn(d,c0+0.1,b5)}}else if(p&&b5===2&&a2&&B.a.D(k,l))n.$2(d,0.5)}b5=d+1
if(b5<r.length){if(!(b5<e))return A.a(o,b5)
b6=!o[b5]&&!A.dh(r[b5])}else b6=!1
if(b6){if(!(b5<r.length))return A.a(r,b5)
c1=b1+r[b5]
if(a8){c2=A.dk(q,c1,!1)
if(c2<=1)n.$4$isOwn$nameWords(d,c2+0.25,!0,2)}if(i&&c1.length>=6&&g+b.length>=6){c3=A.dk(q+b,c1,!1)
if(c3>0&&c3<=1)n.$5$isOwn$lineWords$nameWords(d,c3+0.25,!0,2,2)}}if(i&&!b3&&b0>=5&&g+b.length>=5){c4=q+b
c5=A.dk(c4,b1,!1)
if(c5<=(c4.length>=8?1:0.5))n.$4$isOwn$lineWords(d,c5+0.25,b2,2)
else if(a9===s.length&&B.a.D(b1,c4))n.$3$lineWords(d,0.5,2)}}},
$S:66}
A.kN.prototype={
$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,f){var s,r,q=this,p=q.a,o=a+e
B.b.cp(p,a,o,!0)
s=c?1:0
r=q.r&&f
q.b.$5(q.c+d,q.d+b,q.e+s,q.f+e,r)
B.b.cp(p,a,o,!1)},
$2(a,b){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,!1)},
$3$sameButVowels(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,c)},
$4$isOwn$sameButVowels(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,d)},
$3$isOwn(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,!1)},
$4$isOwn$nameWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,d,!1)},
$5$isOwn$lineWords$nameWords(a,b,c,d,e){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,!1)},
$4$isOwn$lineWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,1,!1)},
$3$lineWords(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,c,1,!1)},
$S:67}
A.jc.prototype={
dS(a){var s,r,q,p,o
t.cs.a(a)
s=this.b
r=A.cA(s,A.v(s).c)
s=A.f([],t.s)
for(q=a.length,p=0;p<a.length;a.length===q||(0,A.y)(a),++p){o=a[p]
if(r.h(0,o))s.push(o)}return s},
dc(a){var s,r=this.b,q=r.length
if(q===0)return'\u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629\u060c \u0648\u0642\u0645 \u0628\u062a\u0635\u0641\u064a\u062a\u0647\u0627 \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+a+'" \u0641\u0642\u0637 \u0648\u062c\u0645\u0639 \u0623\u0633\u0639\u0627\u0631\u0647\u0627.'
if(this.a.length<=120)return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0641\u064a \u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636 \u0647\u064a: ["+B.b.H(r,"\u060c ")+']. \u064a\u062c\u0628 \u0623\u0646 \u062a\u062d\u062a\u0648\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0648\u0627\u062d\u062f \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u062d\u062f\u062f\u0629\u060c \u0648\u064a\u062a\u0645 \u0627\u062d\u062a\u0633\u0627\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0623\u0633\u0639\u0627\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636.'
s=q<=300?q:40
return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 "+q+' \u0635\u0646\u0641\u0627\u064b \u0645\u0639\u062a\u0645\u062f\u0627\u064b \u0644\u0634\u0631\u0643\u0629 "'+a+'" (\u0645\u062b\u0644: '+A.lF(r,0,A.bR(s,"count",t.S),A.v(r).c).H(0,"\u060c ")+'... \u0625\u0644\u062e). \u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0644\u0634\u0631\u0643\u0629.'}}
A.je.prototype={
$1(a){return B.a.k(A.h(a)).length===0},
$S:0}
A.jd.prototype={
$1(a){return t.eM.a(a).a.length===0},
$S:68}
A.eL.prototype={
$0(){return A.oB(this.a)},
$S:26}
A.eK.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.aL.h(0,a)},
$S:0}
A.eP.prototype={
$1(a){return t.k.a(a).b===this.a},
$S:13}
A.eQ.prototype={
$1(a){return B.a.h(this.a,t.k.a(a).b)},
$S:13}
A.eR.prototype={
$2(a,b){var s=t.k
s.a(a)
return B.d.P(s.a(b).b.length,a.b.length)},
$S:70}
A.eS.prototype={
$1(a){return t.k.a(a).b.length===this.a},
$S:13}
A.eT.prototype={
$1(a){var s
A.h(a)
s=this.a
return a.length>s.length&&A.oF(s,a)&&!B.a.h(this.b,a)},
$S:0}
A.kX.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.ab(a,b,c),m=this.a
if(m!=null&&n.a7(m)){s=A.ac(m)
if(a!==s){r=A.ab(s,b,c)
q=A.ab(A.ac(m),A.aD(m),A.aC(m))
m=this.b
p=m!=null?A.ab(A.ac(m),A.aD(m),A.aC(m)):A.ab(2100,1,1)
o=new A.ae(Date.now(),0,!1).ag(864e8)
if(!r.a7(q)&&!r.Y(p)&&!r.Y(o))return r}}return n},
$S:21}
A.kY.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.ab(a,b,c),m=this.a
if(m!=null&&n.a7(m)){s=A.ac(m)
if(a!==s){r=A.ab(s,b,c)
q=A.ab(A.ac(m),A.aD(m),A.aC(m))
m=this.b
p=m!=null?A.ab(A.ac(m),A.aD(m),A.aC(m)):A.ab(2100,1,1)
o=new A.ae(Date.now(),0,!1).ag(864e8)
if(!r.a7(q)&&!r.Y(p)&&!r.Y(o))return r}}return n},
$S:21}
A.kZ.prototype={
$1(a){return B.a.b3(B.d.t(a),2,"0")},
$S:72}
A.jX.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jV.prototype={
$1(a){var s,r=this,q=A.b4(B.a.k(a),!0).toUpperCase()
if(A.n_(q)&&!B.b.h(r.a,q))B.b.m(r.a,q)
s=A.qh(q)
if(A.n_(s)&&!B.b.h(r.a,s))B.b.m(r.a,s)},
$S:73}
A.jU.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.jW.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.T.prototype={
gcs(){var s,r=this.e
if(r==="voucher")return!0
if(r==="product")return!1
s=this.b.toLowerCase()
if(this.d>0)r=B.a.h(s,"\u0641\u0648\u0627\u062a\u0634\u0631")||B.a.h(s,"\u0641\u0648\u062a\u0634\u0631")||B.a.h(s,"\u0642\u0633\u064a\u0645\u0629")||B.a.h(s,"\u0642\u0633\u0627\u0626\u0645")||B.a.h(s,"\u0643\u0627\u0631\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a")||B.a.h(s,"\u0643\u0648\u0628\u0648\u0646")||B.a.h(s,"voucher")||B.a.h(s,"coupon")
else r=!1
return r},
aJ(a){var s=this
return new A.T(s.a,s.b,a,s.d,s.e,s.f)}}
A.aZ.prototype={
gbx(){var s,r=this
if(r.b==="voucher"){s=r.d
return s>0?s:r.w}return r.r==="voucher"?r.w:0}}
A.fR.prototype={}
A.fS.prototype={
$1(a){var s
t.R.a(a)
if(a==null)s=null
else{s=J.a9(a,new A.fT(),t.N)
s=s.R(0,s.$ti.i("l(x.E)").a(new A.fU()))
s=A.n(s,s.$ti.i("d.E"))}return s==null?B.h:s},
$S:24}
A.fT.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.fU.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fJ.prototype={}
A.fK.prototype={
$1(a){var s=a==null?null:B.a.k(J.o(a))
return s==null?"":s},
$S:5}
A.fL.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eM.prototype={}
A.V.prototype={
gap(){var s,r=this.dy
r=r==null?null:r.c
if(r==null){r=this.Q
s=A.v(r)
s=new A.u(r,s.i("l(1)").a(new A.h8()),s.i("u<1>")).gp(0)
r=s}return r},
gb2(){var s,r=this.dy
r=r==null?null:r.d
if(r==null){r=this.as
s=A.v(r)
s=new A.u(r,s.i("l(1)").a(new A.h9()),s.i("u<1>")).gp(0)
r=s}return r},
gac(){return this.gap()>0||this.gb2()>0},
gO(){var s=this.e,r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&this.f>0
else s=r
else s=r
return s},
gdH(){if(this.gO()){var s=this.r
s=s!=null&&s>this.f}else s=!1
return s},
gU(){return this.gO()?B.c.av(this.f-this.w,0,1/0):0},
ga8(){if(this.e!=="combo_spend")var s=this.x==="AND"&&this.y.length>1
else s=!0
return s},
gW(){var s,r=this.cy
if(r.length!==0){s=A.v(r)
return new A.u(r,s.i("l(1)").a(new A.ha()),s.i("u<1>")).V(0,0,new A.hb(),t.i)}return this.ay}}
A.h8.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.h9.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.ha.prototype={
$1(a){return t.G.a(a).gcs()},
$S:19}
A.hb.prototype={
$2(a,b){A.aN(a)
t.G.a(b)
return a+(b.gcs()?b.d*b.c:0)},
$S:25}
A.fX.prototype={
$1(a){var s,r,q,p,o,n=null,m="imageUrl",l=A.a_(t.f.a(a),t.N,t.z),k=l.j(0,"giftId")
k=k==null?n:J.o(k)
if(k==null)k=""
s=l.j(0,"giftName")
s=s==null?n:J.o(s)
if(s==null)s=""
r=A.G(l.j(0,"quantity"))
r=r==null?n:B.c.C(r)
if(r==null)r=1
q=A.G(l.j(0,"unitValue"))
if(q==null)q=n
if(q==null)q=0
p=l.j(0,"giftType")
p=p==null?n:J.o(p)
if(p==null)p="product"
o=A.lO(l.j(0,m))
return new A.T(k,s,r,q,p,(o==null?n:o.length!==0)===!0?A.h(l.j(0,m)):n)},
$S:75}
A.fY.prototype={
$1(a){return t.G.a(a).a.length!==0},
$S:19}
A.fZ.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.h0.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h1.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.h2.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h3.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.h4.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h5.prototype={
$1(a){return B.a.k(J.o(a))},
$S:5}
A.h6.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h7.prototype={
$1(a){var s,r,q,p,o,n,m=null,l=A.a_(t.f.a(a),t.N,t.z),k=l.j(0,"kind"),j=(k==null?m:J.o(k))==="gift"?"gift":"voucher"
k=l.j(0,"imageUrl")
if(k!=null)J.o(k)
k=l.j(0,"id")
k=k==null?m:J.o(k)
if(k==null)k=""
s=l.j(0,"label")
s=s==null?m:J.o(s)
if(s==null)s=""
r=A.G(l.j(0,"voucherAmount"))
if(r==null)r=m
if(r==null)r=0
q=l.j(0,"giftId")
q=q==null?m:J.o(q)
if(q==null)q=""
p=l.j(0,"giftName")
p=p==null?m:J.o(p)
if(p==null)p=""
o=l.j(0,"giftType")
o=o==null?m:J.o(o)
if(o==null)o=j==="voucher"?"voucher":"product"
n=A.G(l.j(0,"unitValue"))
if(n==null)n=m
if(n==null)n=0
l=A.G(l.j(0,"quantity"))
if(l!=null)B.c.C(l)
return new A.aZ(k,j,s,r,q,p,o,n)},
$S:76}
A.h_.prototype={
$1(a){var s
t.bG.a(a)
if(a.b==="gift")s=a.e.length!==0||a.f.length!==0
else s=a.gbx()>0||a.c.length!==0
return s},
$S:77}
A.kJ.prototype={
$1(a){return this.a.$1(A.h(a))},
$S:2}
A.kx.prototype={
$1(a){var s=t.N
return A.p6(this.a.$1(A.h(a)).dP(new A.kw(),s),s)},
$S:78}
A.kw.prototype={
$1(a){return A.h(a)},
$S:2}
A.kH.prototype={
$2(a,b){return this.cE(a,t.x.a(b))},
cE(a,b){var s=0,r=A.ch(t.b),q,p=this,o,n
var $async$$2=A.ck(function(c,d){if(c===1)return A.ce(d,r)
for(;;)switch(s){case 0:o=A
n=B.f
s=3
return A.bp(A.tu(A.lN(p.a.call(null,a,B.f.Z(b,null))),t.N),$async$$2)
case 3:q=o.pw(n.ab(d,null))
s=1
break
case 1:return A.cf(q,r)}})
return A.cg($async$$2,r)},
$S:20}
A.bM.prototype={
F(a){var s=this.a.j(0,a)
return B.a.k(A.j(s==null?"":s))},
gbz(){var s="receiptSignature",r=this.a
return r.j(0,s)==null?null:new A.bM(A.a_(t.f.a(r.j(0,s)),t.N,t.z))},
$ie2:1}
A.ef.prototype={
b6(a,b){var s=this.a.j(0,a)
return A.j(s==null?b:s)},
aM(a){return this.b6(a,"")},
bE(a){var s=A.G(this.a.j(0,a))
s=s==null?null:B.c.C(s)
return s==null?0:s},
gct(){var s=A.G(this.a.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gbC(){var s,r,q,p,o,n=this,m=n.b
if(m===$){s=A.f([],t.n)
for(r=J.F(A.bq(n.a.j(0,"promotionalRules"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(A.mN(A.a_(q.a(r.gn()),p,o),""))
n.b!==$&&A.nT()
n.b=s
m=s}return m},
gcg(){var s,r,q,p,o,n=this,m=n.c
if(m===$){s=A.f([],t.ft)
for(r=J.F(A.bq(n.a.j(0,"registeredBranches"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(new A.bM(A.a_(q.a(r.gn()),p,o)))
n.c!==$&&A.nT()
n.c=s
m=s}return m}}
A.kU.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this.a,a4=A.j(a3.j(0,"reading"))
a3=A.G(a3.j(0,"imageCount"))
a3=a3==null?null:B.c.C(a3)
if(a3==null)a3=1
s=new A.e6()
$.l5()
s.bG()
r=this.b
q=r.aM("targetCompany")
p=r.gct()
o=r.a
n=A.b1(o.j(0,"requiredProducts"))
m=this.c
l=t.N
l=A.S(l,l)
for(k=m.length,j=0;j<m.length;m.length===k||(0,A.y)(m),++j){i=m[j]
l.q(0,i.a,i.b)}k=r.aM("retailChainName")
h=A.b1(o.j(0,"allowedBranches"))
g=J.L(o.j(0,"isAllBranches"),!1)
f=r.gcg()
e=A.b1(o.j(0,"campaignBranchIds"))
d=A.b1(o.j(0,"campaignBranchNames"))
c=o.j(0,"startMs")
c=c==null?null:A.mv(B.c.C(A.dg(c)))
b=o.j(0,"endMs")
b=b==null?null:A.mv(B.c.C(A.dg(b)))
a=J.L(o.j(0,"allowMultipleChances"),!0)
a0=r.b6("multiplierBasis","both")
a1=r.bE("maxChancesPerReceipt")
a2=r.gbC()
r=r.b6("spendLadderMode","exclusive")
return A.cO(a4,0,J.L(o.j(0,"allowComplementaryReceipts"),!0),a,h,e,d,l,m,b,a3,!g,a1,p,a0,"server",a2,f,n,k,r,c,s,q)},
$S:80}
A.l2.prototype={
$1(a){var s
t.W.a(a)
s=t.N
return A.ap(["name",a.a,"barcode",a.b],s,s)},
$S:81}
A.kV.prototype={
$2(a,b){return A.al(a)+t.E.a(b).b},
$S:10};(function aliases(){var s=J.bj.prototype
s.cH=s.t
s=A.d.prototype
s.R=s.X})();(function installTearOffs(){var s=hunkHelpers._static_2,r=hunkHelpers.installInstanceTearOff,q=hunkHelpers._static_0,p=hunkHelpers._static_1,o=hunkHelpers.installStaticTearOff,n=hunkHelpers._instance_0u
s(J,"r5","pf",82)
r(J.b7.prototype,"gdd",1,1,null,["$2","$1"],["cj","h"],33,0,0)
q(A,"ri","pj",29)
p(A,"rD","qp",11)
p(A,"rE","qq",11)
p(A,"rF","qr",11)
q(A,"nI","ry",4)
o(A,"rK",5,null,["$5"],["rr"],84,0)
o(A,"rP",4,null,["$1$4","$4"],["kG",function(a,b,c,d){return A.kG(a,b,c,d,t.z)}],85,0)
o(A,"rR",5,null,["$2$5","$5"],["lS",function(a,b,c,d,e){var m=t.z
return A.lS(a,b,c,d,e,m,m)}],86,0)
o(A,"rQ",6,null,["$3$6"],["nB"],87,0)
o(A,"rN",4,null,["$1$4","$4"],["nz",function(a,b,c,d){return A.nz(a,b,c,d,t.z)}],88,0)
o(A,"rO",4,null,["$2$4","$4"],["nA",function(a,b,c,d){var m=t.z
return A.nA(a,b,c,d,m,m)}],89,0)
o(A,"rM",4,null,["$3$4","$4"],["ny",function(a,b,c,d){var m=t.z
return A.ny(a,b,c,d,m,m,m)}],90,0)
o(A,"rI",5,null,["$5"],["rq"],91,0)
o(A,"rS",4,null,["$4"],["nC"],92,0)
o(A,"rH",5,null,["$5"],["rp"],93,0)
o(A,"rG",5,null,["$5"],["ro"],94,0)
o(A,"rL",4,null,["$4"],["rs"],95,0)
o(A,"rJ",5,null,["$5"],["nx"],96,0)
p(A,"t1","qV",22)
p(A,"tv","pD",1)
p(A,"tx","mU",1)
p(A,"nP","pS",1)
p(A,"m0","cL",2)
s(A,"tw","mS",6)
n(A.cJ.prototype,"gcO","cP",4)
p(A,"tm","rv",97)
p(A,"nR","rj",98)
p(A,"tC","rU",2)
p(A,"tD","kT",23)
p(A,"tF","tj",2)
p(A,"tH","tA",2)
p(A,"tG","tp",2)
p(A,"tE","ez",23)
s(A,"tt","lV",20)})();(function inheritance(){var s=hunkHelpers.mixin,r=hunkHelpers.inherit,q=hunkHelpers.inheritMany
r(A.k,null)
q(A.k,[A.lj,J.dF,A.cP,J.bu,A.R,A.A,A.jR,A.d,A.aq,A.cC,A.bK,A.cS,A.cQ,A.cV,A.W,A.bm,A.K,A.aG,A.cr,A.bN,A.b_,A.bi,A.jZ,A.fF,A.cs,A.d7,A.fA,A.b9,A.ax,A.b8,A.bA,A.d_,A.c9,A.e7,A.er,A.ki,A.aR,A.ej,A.et,A.d8,A.ed,A.aH,A.am,A.eg,A.bd,A.a5,A.ee,A.ep,A.Q,A.cc,A.cd,A.ev,A.cZ,A.em,A.aF,A.de,A.eu,A.dy,A.dA,A.kl,A.ae,A.av,A.dV,A.cR,A.k7,A.fo,A.U,A.ag,A.es,A.e6,A.e3,A.bH,A.fE,A.bD,A.e_,A.I,A.cJ,A.bP,A.P,A.bY,A.cp,A.au,A.bw,A.fl,A.jc,A.T,A.aZ,A.fR,A.fJ,A.eM,A.V,A.bM,A.ef])
q(J.dF,[J.dI,J.cu,J.Z,J.cv,J.cw,J.c1,J.b7])
q(J.Z,[J.bj,J.E,A.c2,A.cF])
q(J.bj,[J.dW,J.bJ,J.aw])
r(J.dH,A.cP)
r(J.fv,J.E)
q(J.c1,[J.ct,J.dJ])
q(A.R,[A.cz,A.bb,A.dK,A.ea,A.e4,A.ei,A.cy,A.ds,A.aX,A.cU,A.e9,A.c6,A.dz])
r(A.c7,A.A)
r(A.bx,A.c7)
q(A.d,[A.w,A.ba,A.u,A.jY,A.jS,A.bL,A.ec,A.eq,A.bn])
q(A.w,[A.x,A.aQ,A.af,A.a3,A.cY])
q(A.x,[A.bI,A.C,A.en,A.el])
r(A.b5,A.ba)
q(A.K,[A.c8,A.aP,A.cX,A.ek])
r(A.cB,A.c8)
r(A.aT,A.aG)
q(A.aT,[A.aU,A.d4,A.ak,A.cb,A.d5,A.bg])
r(A.by,A.cr)
q(A.b_,[A.c0,A.d6,A.df])
q(A.c0,[A.an,A.b6])
q(A.bi,[A.dw,A.dx,A.e8,A.kP,A.kR,A.k1,A.k0,A.ky,A.kg,A.k6,A.kr,A.fC,A.fq,A.l_,A.l0,A.l1,A.fO,A.fP,A.fQ,A.fN,A.iP,A.iQ,A.iR,A.iS,A.iU,A.iO,A.hy,A.hA,A.hC,A.iN,A.iJ,A.iM,A.iK,A.iL,A.j8,A.j6,A.j7,A.j5,A.iF,A.j0,A.iA,A.iB,A.iC,A.ja,A.im,A.io,A.il,A.hq,A.hs,A.hu,A.hv,A.hx,A.hl,A.hm,A.hn,A.hi,A.hj,A.hk,A.iD,A.iE,A.hc,A.hd,A.he,A.iG,A.iH,A.iI,A.ip,A.ir,A.is,A.iv,A.iw,A.it,A.j2,A.j3,A.j1,A.ih,A.ii,A.iX,A.iZ,A.j_,A.iY,A.i9,A.hE,A.hF,A.hG,A.hN,A.hO,A.hP,A.hQ,A.hR,A.hS,A.hT,A.hU,A.hH,A.hI,A.hJ,A.hK,A.hL,A.hM,A.hD,A.ib,A.ic,A.hW,A.hX,A.hY,A.i1,A.i2,A.i3,A.i4,A.i5,A.i6,A.i7,A.i8,A.hZ,A.i_,A.i0,A.hg,A.iy,A.ie,A.ig,A.jf,A.jg,A.jh,A.ji,A.jj,A.fn,A.eB,A.eC,A.eD,A.eE,A.eF,A.eG,A.eH,A.eI,A.eJ,A.jo,A.jp,A.jq,A.jB,A.jm,A.jI,A.jJ,A.jK,A.jM,A.jr,A.jt,A.ju,A.jw,A.jx,A.jy,A.jz,A.jA,A.jC,A.jD,A.jE,A.jG,A.jQ,A.jP,A.jl,A.eN,A.f0,A.fe,A.eV,A.eY,A.eZ,A.f_,A.eW,A.f9,A.fa,A.fc,A.fb,A.eX,A.fg,A.fh,A.fi,A.f8,A.f2,A.f3,A.f4,A.f5,A.f6,A.f7,A.kA,A.l3,A.kL,A.kM,A.kN,A.je,A.jd,A.eK,A.eP,A.eQ,A.eS,A.eT,A.kX,A.kY,A.kZ,A.jX,A.jV,A.jU,A.jW,A.fS,A.fT,A.fU,A.fK,A.fL,A.h8,A.h9,A.ha,A.fX,A.fY,A.fZ,A.h0,A.h1,A.h2,A.h3,A.h4,A.h5,A.h6,A.h7,A.h_,A.kJ,A.kx,A.kw,A.l2])
q(A.dw,[A.fG,A.k2,A.k3,A.kt,A.ks,A.k8,A.kc,A.kb,A.ka,A.k9,A.kf,A.ke,A.kd,A.k5,A.k4,A.kq,A.kp,A.kF,A.dB,A.ho,A.hp,A.iq,A.ix,A.fW,A.fV,A.jL,A.jn,A.eO,A.eL,A.kU])
r(A.cH,A.bb)
q(A.e8,[A.e5,A.c_])
q(A.dx,[A.fw,A.kQ,A.kz,A.kK,A.kh,A.ft,A.fB,A.fD,A.km,A.fs,A.fr,A.iT,A.iV,A.hz,A.hB,A.iW,A.j9,A.ij,A.ik,A.hr,A.ht,A.hw,A.iu,A.j4,A.jN,A.jO,A.js,A.jv,A.jF,A.jH,A.jk,A.fd,A.eR,A.hb,A.kH,A.kV])
r(A.cx,A.aP)
q(A.cF,[A.dM,A.c3])
q(A.c3,[A.d0,A.d2])
r(A.d1,A.d0)
r(A.cD,A.d1)
r(A.d3,A.d2)
r(A.cE,A.d3)
q(A.cD,[A.dN,A.dO])
q(A.cE,[A.dP,A.dQ,A.dR,A.dS,A.dT,A.cG,A.dU])
r(A.d9,A.ei)
r(A.cW,A.eg)
q(A.cc,[A.eh,A.eo])
r(A.be,A.d6)
r(A.cT,A.df)
r(A.dL,A.cy)
r(A.fx,A.dy)
q(A.dA,[A.fz,A.fy])
r(A.kk,A.kl)
q(A.aX,[A.cM,A.dE])
s(A.c7,A.bm)
s(A.d0,A.A)
s(A.d1,A.W)
s(A.d2,A.A)
s(A.d3,A.W)
s(A.c8,A.de)
s(A.df,A.eu)})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{c:"int",t:"double",ay:"num",b:"String",l:"bool",ag:"Null",q:"List",k:"Object",B:"Map",X:"JSObject"},mangledNames:{},types:["l(b)","l(V)","b(b)","b(aY)","~()","b(@)","c(V,V)","l(P)","T(T)","P(P)","c(c,I)","~(~())","t(t,P)","l(U<c,b>)","l(c)","~(@)","ag()","~(@,@)","~(k?,k?)","l(T)","ao<B<b,bD>>(b,q<B<b,b>>)","ae(c,c,c)","@(@)","ao<b>(b)","q<b>(k?)","t(t,T)","b()","ag(@)","t(t,t)","c()","t(t,I)","~(q<I>)","q<I>(q<I>)","l(c4[c])","q<I>(q<V>{generalAcceptedLines:as<b>?})","c(I,I)","q<I>()","q<V>()","ag(~())","c(U<V,c>,U<V,c>)","l(au)","P(b)","as<b>(b)","as<b>()","l(P,P)","ag(@,ah)","b(B<b,b>)","@(b)","q<bP>()","ag(aw,aw)","b(e2)","l(+(b,b))","P(@)","B<b,@>(P)","~(c,@)","bw()","l(I)","c(c,P)","b?()","t(V)","b(I)","b(t)","au()","l(bG)","l(q<b>,c)","@(@,b)","~(c,t,c,c,l)","~(c,t{isOwn:l,lineWords:c,nameWords:c,sameButVowels:l})","l(+barcode,name(b,b))","X(k,ah)","c(U<c,b>,U<c,b>)","k?(k?)","b(c)","~(b)","0&()","T(@)","aZ(B<@,@>)","l(aZ)","X(b)","ag(k,ah)","ao<bY>()","B<b,b>(au)","c(@,@)","q<b>(l(b))","~(m?,D?,m,k,ah)","0^(m?,D?,m,0^())<k?>","0^(m?,D?,m,0^(1^),1^)<k?,k?>","0^(m?,D?,m,0^(1^,2^),1^,2^)<k?,k?,k?>","0^()(m,D,m,0^())<k?>","0^(1^)(m,D,m,0^(1^))<k?,k?>","0^(1^,2^)(m,D,m,0^(1^,2^))<k?,k?,k?>","am?(m,D,m,k,ah?)","~(m?,D?,m,~())","aS(m,D,m,av,~())","aS(m,D,m,av,~(aS))","~(m,D,m,b)","m(m?,D?,m,eb?,B<k?,k?>?)","~(aw)","B<b,@>(k?)","b(U<c,V>)"],interceptorsByTag:null,leafTags:null,arrayRti:Symbol("$ti"),rttc:{"2;":(a,b)=>c=>c instanceof A.aU&&a.b(c.a)&&b.b(c.b),"2;barcode,name":(a,b)=>c=>c instanceof A.d4&&a.b(c.a)&&b.b(c.b),"2;brands,company":(a,b)=>c=>c instanceof A.ak&&a.b(c.a)&&b.b(c.b),"2;eligibleNet,invoiceNet":(a,b)=>c=>c instanceof A.cb&&a.b(c.a)&&b.b(c.b),"2;indices,results":(a,b)=>c=>c instanceof A.d5&&a.b(c.a)&&b.b(c.b),"2;name,size":(a,b)=>c=>c instanceof A.bg&&a.b(c.a)&&b.b(c.b)}}
A.qJ(v.typeUniverse,JSON.parse('{"aw":"bj","dW":"bj","bJ":"bj","u_":"c2","dI":{"l":[],"M":[]},"cu":{"M":[]},"Z":{"X":[]},"bj":{"Z":[],"X":[]},"E":{"q":["1"],"Z":[],"w":["1"],"X":[],"d":["1"]},"dH":{"cP":[]},"fv":{"E":["1"],"q":["1"],"Z":[],"w":["1"],"X":[],"d":["1"]},"bu":{"J":["1"]},"c1":{"t":[],"ay":[],"az":["ay"]},"ct":{"t":[],"c":[],"ay":[],"az":["ay"],"M":[]},"dJ":{"t":[],"ay":[],"az":["ay"],"M":[]},"b7":{"b":[],"az":["b"],"c4":[],"M":[]},"cz":{"R":[]},"bx":{"A":["c"],"bm":["c"],"q":["c"],"w":["c"],"d":["c"],"A.E":"c","bm.E":"c"},"w":{"d":["1"]},"x":{"w":["1"],"d":["1"]},"bI":{"x":["1"],"w":["1"],"d":["1"],"x.E":"1","d.E":"1"},"aq":{"J":["1"]},"ba":{"d":["2"],"d.E":"2"},"b5":{"ba":["1","2"],"w":["2"],"d":["2"],"d.E":"2"},"cC":{"J":["2"]},"C":{"x":["2"],"w":["2"],"d":["2"],"x.E":"2","d.E":"2"},"u":{"d":["1"],"d.E":"1"},"bK":{"J":["1"]},"jY":{"d":["1"],"d.E":"1"},"cS":{"J":["1"]},"jS":{"d":["1"],"d.E":"1"},"cQ":{"J":["1"]},"bL":{"d":["1"],"d.E":"1"},"cV":{"J":["1"]},"c7":{"A":["1"],"bm":["1"],"q":["1"],"w":["1"],"d":["1"]},"en":{"x":["c"],"w":["c"],"d":["c"],"x.E":"c","d.E":"c"},"cB":{"K":["c","1"],"de":["c","1"],"B":["c","1"],"K.K":"c","K.V":"1"},"aU":{"aT":[],"aG":[]},"d4":{"aT":[],"aG":[]},"ak":{"aT":[],"aG":[]},"cb":{"aT":[],"aG":[]},"d5":{"aT":[],"aG":[]},"bg":{"aT":[],"aG":[]},"cr":{"B":["1","2"]},"by":{"cr":["1","2"],"B":["1","2"]},"bN":{"J":["1"]},"c0":{"b_":["1"],"as":["1"],"w":["1"],"d":["1"]},"an":{"c0":["1"],"b_":["1"],"as":["1"],"w":["1"],"d":["1"]},"b6":{"c0":["1"],"b_":["1"],"as":["1"],"w":["1"],"d":["1"]},"cH":{"bb":[],"R":[]},"dK":{"R":[]},"ea":{"R":[]},"d7":{"ah":[]},"bi":{"bz":[]},"dw":{"bz":[]},"dx":{"bz":[]},"e8":{"bz":[]},"e5":{"bz":[]},"c_":{"bz":[]},"e4":{"R":[]},"aP":{"K":["1","2"],"ll":["1","2"],"B":["1","2"],"K.K":"1","K.V":"2"},"aQ":{"w":["1"],"d":["1"],"d.E":"1"},"b9":{"J":["1"]},"af":{"w":["1"],"d":["1"],"d.E":"1"},"ax":{"J":["1"]},"a3":{"w":["U<1,2>"],"d":["U<1,2>"],"d.E":"U<1,2>"},"b8":{"J":["U<1,2>"]},"cx":{"aP":["1","2"],"K":["1","2"],"ll":["1","2"],"B":["1","2"],"K.K":"1","K.V":"2"},"aT":{"aG":[]},"bA":{"qb":[],"c4":[]},"d_":{"bG":[],"aY":[]},"ec":{"d":["bG"],"d.E":"bG"},"c9":{"J":["bG"]},"e7":{"aY":[]},"eq":{"d":["aY"],"d.E":"aY"},"er":{"J":["aY"]},"c2":{"Z":[],"X":[],"M":[]},"cF":{"Z":[],"X":[]},"dM":{"Z":[],"X":[],"M":[]},"c3":{"aA":["1"],"Z":[],"X":[]},"cD":{"A":["t"],"q":["t"],"aA":["t"],"Z":[],"w":["t"],"X":[],"d":["t"],"W":["t"]},"cE":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"]},"dN":{"A":["t"],"q":["t"],"aA":["t"],"Z":[],"w":["t"],"X":[],"d":["t"],"W":["t"],"M":[],"A.E":"t","W.E":"t"},"dO":{"A":["t"],"q":["t"],"aA":["t"],"Z":[],"w":["t"],"X":[],"d":["t"],"W":["t"],"M":[],"A.E":"t","W.E":"t"},"dP":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"dQ":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"dR":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"dS":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"dT":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"cG":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"dU":{"A":["c"],"q":["c"],"aA":["c"],"Z":[],"w":["c"],"X":[],"d":["c"],"W":["c"],"M":[],"A.E":"c","W.E":"c"},"ei":{"R":[]},"d9":{"bb":[],"R":[]},"am":{"R":[]},"d8":{"aS":[]},"aH":{"J":["1"]},"bn":{"d":["1"],"d.E":"1"},"cW":{"eg":["1"]},"a5":{"ao":["1"]},"cc":{"m":[]},"eh":{"cc":[],"m":[]},"eo":{"cc":[],"m":[]},"cd":{"D":[]},"ev":{"eb":[]},"cX":{"K":["1","2"],"B":["1","2"],"K.K":"1","K.V":"2"},"cY":{"w":["1"],"d":["1"],"d.E":"1"},"cZ":{"J":["1"]},"be":{"b_":["1"],"mE":["1"],"as":["1"],"w":["1"],"d":["1"]},"aF":{"J":["1"]},"A":{"q":["1"],"w":["1"],"d":["1"]},"K":{"B":["1","2"]},"c8":{"K":["1","2"],"de":["1","2"],"B":["1","2"]},"b_":{"as":["1"],"w":["1"],"d":["1"]},"d6":{"b_":["1"],"as":["1"],"w":["1"],"d":["1"]},"cT":{"b_":["1"],"eu":["1"],"as":["1"],"w":["1"],"d":["1"]},"ek":{"K":["b","@"],"B":["b","@"],"K.K":"b","K.V":"@"},"el":{"x":["b"],"w":["b"],"d":["b"],"x.E":"b","d.E":"b"},"cy":{"R":[]},"dL":{"R":[]},"ae":{"az":["ae"]},"t":{"ay":[],"az":["ay"]},"av":{"az":["av"]},"c":{"ay":[],"az":["ay"]},"q":{"w":["1"],"d":["1"]},"ay":{"az":["ay"]},"bG":{"aY":[]},"as":{"w":["1"],"d":["1"]},"b":{"az":["b"],"c4":[]},"ds":{"R":[]},"bb":{"R":[]},"aX":{"R":[]},"cM":{"R":[]},"dE":{"R":[]},"cU":{"R":[]},"e9":{"R":[]},"c6":{"R":[]},"dz":{"R":[]},"dV":{"R":[]},"cR":{"R":[]},"es":{"ah":[]},"e3":{"J":["c"]},"bH":{"qi":[]},"bM":{"e2":[]},"pa":{"q":["c"],"w":["c"],"d":["c"]},"qn":{"q":["c"],"w":["c"],"d":["c"]},"qm":{"q":["c"],"w":["c"],"d":["c"]},"p8":{"q":["c"],"w":["c"],"d":["c"]},"qk":{"q":["c"],"w":["c"],"d":["c"]},"p9":{"q":["c"],"w":["c"],"d":["c"]},"ql":{"q":["c"],"w":["c"],"d":["c"]},"p4":{"q":["t"],"w":["t"],"d":["t"]},"p5":{"q":["t"],"w":["t"],"d":["t"]}}'))
A.qI(v.typeUniverse,JSON.parse('{"w":1,"c7":1,"c3":1,"c8":2,"d6":1,"df":1,"dy":2,"dA":2}'))
var u={i:"(^|\\s)(\u0627\u0644\u062f\u0631\u0629|\u0627\u0644\u062f\u0631\u0647|\u062f\u0631\u0629|\u062f\u0631\u0647|\u062f\\s*\u0631\\s*[\u0647\u0629]|dorra|durra)(\\s|$)",c:"Error handler must accept one Object or one Object and a StackTrace as arguments, and return a value of the returned future's type",b:"\u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0639\u062a\u0645\u062f",l:"\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b \u0648\u063a\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631",d:"\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."}
var t=(function rtii(){var s=A.a2
return{cR:s("bY"),t:s("am"),W:s("au"),e8:s("bx"),gb:s("az<@>"),P:s("an<b>"),dy:s("ae"),w:s("av"),gw:s("w<@>"),C:s("R"),O:s("P"),Z:s("bz"),r:s("b6<b>"),cs:s("d<b>"),hf:s("d<@>"),d:s("E<au>"),c:s("E<P>"),ce:s("E<T>"),ez:s("E<B<b,k>>"),gE:s("E<B<b,b>>"),c7:s("E<B<b,@>>"),q:s("E<I>"),n:s("E<V>"),cg:s("E<+barcode,name(b,b)>"),dM:s("E<aZ>"),s:s("E<b>"),ft:s("E<bM>"),fs:s("E<bP>"),gn:s("E<@>"),Y:s("E<c>"),bM:s("E<B<b,@>?>"),T:s("cu"),m:s("X"),g:s("aw"),aU:s("aA<@>"),aX:s("Z"),G:s("T"),dl:s("q<P>"),x:s("q<B<b,b>>"),bz:s("q<I>"),gP:s("q<I>()"),L:s("q<V>"),h:s("q<b>"),cl:s("q<bP>"),j:s("q<@>"),bW:s("q<c>"),d7:s("q<B<b,@>?>"),bg:s("U<V,c>"),fn:s("U<c,V>"),k:s("U<c,b>"),b:s("B<b,bD>"),ck:s("B<b,b>"),o:s("B<b,@>"),f:s("B<@,@>"),E:s("I"),a:s("ag"),K:s("k"),eh:s("c4"),gI:s("bD"),p:s("V"),dj:s("e2"),gT:s("u4"),bQ:s("+()"),fz:s("+(b,b)"),eM:s("+barcode,name(b,b)"),e:s("bG"),bG:s("aZ"),u:s("as<b>"),l:s("ah"),N:s("b"),gQ:s("b(aY)"),aF:s("aS"),dm:s("M"),eK:s("bb"),ak:s("bJ"),am:s("cT<b>"),U:s("u<b>"),v:s("m"),_:s("a5<@>"),el:s("bn<+(b,b)>"),c3:s("bn<b>"),ek:s("Q<~(m,D,m,k,ah)>"),y:s("l"),al:s("l(k)"),Q:s("l(b)"),i:s("t"),z:s("@"),fO:s("@()"),A:s("@(k)"),B:s("@(k,ah)"),S:s("c"),eH:s("ao<ag>?"),an:s("X?"),b6:s("q<P>?"),bk:s("q<b>?"),R:s("q<@>?"),fF:s("B<@,@>?"),aK:s("B<k?,k?>?"),X:s("k?"),g5:s("as<b>?"),gO:s("ah?"),dk:s("b?"),ey:s("b(aY)?"),D:s("m?"),I:s("D?"),fr:s("eb?"),F:s("bd<@,@>?"),V:s("em?"),fQ:s("l?"),cD:s("t?"),h6:s("c?"),e6:s("ay?"),J:s("ay"),H:s("~"),M:s("~()"),cA:s("~(b,@)"),cB:s("~(aS)")}})();(function constants(){var s=hunkHelpers.makeConstList
B.N=J.dF.prototype
B.b=J.E.prototype
B.d=J.ct.prototype
B.c=J.c1.prototype
B.a=J.b7.prototype
B.O=J.aw.prototype
B.P=J.Z.prototype
B.w=J.dW.prototype
B.r=J.bJ.prototype
B.t=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.D=function() {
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
B.I=function(getTagFallback) {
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
B.E=function(hooks) {
  if (typeof dartExperimentalFixupGetTag != "function") return hooks;
  hooks.getTag = dartExperimentalFixupGetTag(hooks.getTag);
}
B.H=function(hooks) {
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
B.G=function(hooks) {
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
B.F=function(hooks) {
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
B.u=function(hooks) { return hooks; }

B.f=new A.fx()
B.J=new A.dV()
B.o=new A.e_()
B.i=new A.jR()
B.e=new A.eo()
B.l=new A.es()
B.K=new A.cp(null,"no_rules")
B.p={}
B.k=new A.an(B.p,0,t.P)
B.L=new A.bw(B.k,B.k)
B.M=new A.av(0)
B.Q=new A.fy(null)
B.R=new A.fz(null)
B.S=s(["\u06f0","\u06f1","\u06f2","\u06f3","\u06f4","\u06f5","\u06f6","\u06f7","\u06f8","\u06f9"],t.s)
B.v=s(["0","1","2","3","4","5","6","7","8","9"],t.s)
B.a_=s(["\u0643\u0627\u062f\u0628\u0648\u0631\u064a","\u0643\u062f\u0628\u0648\u0631\u064a","cadbury","\u062f\u064a\u0631\u064a \u0645\u064a\u0644\u0643","\u062f\u064a\u0631\u0649 \u0645\u064a\u0644\u0643","dairy milk","\u0645\u0648\u0631\u0648","moro","\u0628\u0627\u0628\u0644\u064a","\u0628\u0627\u0628\u0644\u0649","bubbly","\u0627\u0648\u0631\u064a\u0648","\u0623\u0648\u0631\u064a\u0648","oreo","\u0628\u0648\u0631\u064a\u0648","\u0645\u0627\u0646\u062f\u0648\u0644\u064a\u0646","\u0645\u0646\u062f\u0648\u0644\u064a\u0646","mandolin","\u0641\u0644\u064a\u0643","flake","\u0633\u064a \u062f\u064a \u0627\u0645","\u0633\u0649 \u062f\u0649 \u0627\u0645","cdm","\u062a\u0648\u0643","tuc","\u062a\u0631\u0627\u064a\u062f\u0646\u062a","trident","\u0643\u0644\u0648\u0631\u062a\u0633","clorets","\u0647\u0648\u0644\u0632","halls","\u062a\u0627\u0646\u062c","tang"],t.s)
B.a1=s(["\u0634\u0631\u0643\u0647","\u0634\u0631\u0643\u0629","company","\u0643\u0644 \u0645\u0646\u062a\u062c\u0627\u062a","\u062c\u0645\u064a\u0639 \u0645\u0646\u062a\u062c\u0627\u062a","all products"],t.s)
B.a5=s(["\u0660","\u0661","\u0662","\u0663","\u0664","\u0665","\u0666","\u0667","\u0668","\u0669"],t.s)
B.aa=s(["\u0635\u0648\u0631","\u0634\u0627\u0634","\u0648\u0627\u0636\u062d","\u0645\u0642\u0644\u0648\u0628","\u062a\u0627\u0631\u064a\u062e","\u0641\u0631\u0639","\u0641\u0631\u0648\u0639","\u0633\u0644\u0633\u0644","\u062a\u0644\u0627\u0639\u0628","\u0634\u0637\u0628","\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","\u0628\u0648\u0646","\u0645\u0643\u0631\u0631","\u0643\u0645\u064a","\u0642\u0637\u0639"],t.s)
B.ac=s(["\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u062c\u0645\u0644\u0647 \u0645\u0627\u0631\u0643\u062a","\u0628\u064a\u062a \u0627\u0644\u062c\u0645\u0644\u0647","\u062e\u064a\u0631 \u0632\u0645\u0627\u0646","\u0647\u0627\u064a\u0628\u0631 \u0648\u0627\u0646","\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a","fatha..a","fathalla"],t.s)
B.be=s([],t.d)
B.m=s([],t.c)
B.bf=s([],t.ce)
B.bg=s([],t.n)
B.bh=s([],A.a2("E<e2>"))
B.bi=s([],t.dM)
B.h=s([],t.s)
B.af=s([],A.a2("E<k?>"))
B.ak=s(["\u0639\u0628\u0648\u0631","\u0631\u062d\u0627\u0628","\u0633\u0645\u0648\u062d\u0647","\u0633\u062a\u0627\u0646\u0644\u064a","\u062c\u0627\u0631\u062f\u064a\u0646\u064a\u0627","\u0639\u062c\u0645\u064a","\u0645\u062d\u0644\u0647","\u062a\u062c\u0645\u0639","\u0627\u0643\u062a\u0648\u0628\u0631","\u0645\u0646\u0635\u0648\u0631\u0647","\u0634\u0628\u064a\u0646","\u0645\u0646\u062a\u0632\u0647","\u0645\u064a\u0627\u0645\u064a","\u062c\u0646\u0627\u0643\u0644\u064a\u0633"],t.s)
B.a4=s(["\u062f\u064a\u0641\u0627","diva","\u062f\u064a\u0641\u0627\u062a\u0648\u0644","divatol","\u0641\u064a\u0628\u0627","feba","\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643","maxel magic","\u0641\u0644\u0641\u064a\u062a\u0627","velveta","\u0643\u0644\u0648\u0631\u064a\u0644","clorel","\u0633\u0628\u064a\u062f","speed","\u062c\u0644\u0627\u0633\u064a","glassy","\u0631\u0627\u0628\u064a\u062f\u0648","rapido","\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633","super max"],t.s)
B.W=s(["\u0627\u062f\u0643\u0648","adco"],t.s)
B.aD=new A.ak(B.a4,B.W)
B.ah=s(["\u0643\u064a\u062a \u0643\u0627\u062a","kitkat","\u0646\u0633\u0643\u0627\u0641\u064a\u0647","\u0646\u0633\u0643\u0627\u0641\u064a\u0629","nescafe","\u0633\u064a\u0631\u064a\u0644\u0627\u0643","cerelac","\u0627\u0633 26","s 26","\u0646\u0633\u0643\u0648\u064a\u0643","nesquik","\u0645\u0627\u062c\u064a","maggi","\u0646\u064a\u062f\u0648","nido"],t.s)
B.ai=s(["\u0646\u0633\u062a\u0644\u0647","\u0646\u0633\u062a\u0644\u0629","nestle"],t.s)
B.aB=new A.ak(B.ah,B.ai)
B.a2=s(["\u0633\u064a\u062c\u0646\u0627\u0644","signal","\u0643\u0644\u0648\u0633 \u0627\u0628","\u0643\u0644\u0648\u0633\u0627\u0628","closeup","\u0631\u064a\u0643\u0633\u0648\u0646\u0627","rexona","axe","\u062f\u0648\u0641","dove","\u0644\u0648\u0643\u0633","lux","\u0635\u0627\u0646\u0633\u064a\u0644\u0643","\u0635\u0646\u0633\u064a\u0644\u0643","sunsilk","\u0643\u0644\u064a\u0631","clear","\u062a\u0631\u064a\u0632\u064a\u0645\u064a","tresemme","\u0644\u0627\u064a\u0641 \u0628\u0648\u064a","\u0644\u0627\u064a\u0641\u0628\u0648\u064a","lifebuoy","\u0643\u0646\u0648\u0631","knorr","\u0644\u064a\u0628\u062a\u0648\u0646","lipton","\u0641\u0627\u0632\u0644\u064a\u0646","vaseline"],t.s)
B.a3=s(["\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631","unilever"],t.s)
B.aF=new A.ak(B.a2,B.a3)
B.ag=s(["\u0645\u0648\u0644\u062a\u0648","molto","\u0647\u0648\u0647\u0648\u0632","hohos","\u062a\u0648\u064a\u0646\u0643\u064a\u0632","twinkies","\u0641\u0631\u064a\u0633\u0643\u0627","freska","\u0628\u064a\u0643 \u0631\u0648\u0644\u0632","\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633","\u0645\u064a\u0645\u064a\u0643\u0633","mimix","\u0627\u0648\u0646\u064a\u0631\u0648","oniro"],t.s)
B.ab=s(["\u0627\u064a\u062f\u064a\u062a\u0627","edita"],t.s)
B.aE=new A.ak(B.ag,B.ab)
B.U=s(["\u0627\u0631\u064a\u0627\u0644","ariel","\u062a\u0627\u064a\u062f","tide","\u0628\u0648\u0646\u0643\u0633","bonux","\u062f\u0627\u0648\u0646\u064a","downy","\u0641\u064a\u0631\u064a","fairy","\u0628\u0627\u0645\u0628\u0631\u0632","pampers","\u0628\u0627\u0646\u062a\u064a\u0646","pantene","\u0647\u064a\u062f \u0627\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632","head shoulders","\u0627\u0648\u0644\u0648\u064a\u0632","always","\u062c\u064a\u0644\u064a\u062a","gillette"],t.s)
B.a0=s(["\u0628\u0631\u0648\u0643\u062a\u0631","p g"],t.s)
B.aC=new A.ak(B.U,B.a0)
B.V=s(["\u0639\u0627\u0641\u064a\u0647","afia","\u0647\u0646\u0627\u062f\u064a","hanadi","\u0645\u0643\u0631\u0648\u0646\u062a\u0648","macaronto"],t.s)
B.a9=s(["\u0635\u0627\u0641\u0648\u0644\u0627","savola"],t.s)
B.aH=new A.ak(B.V,B.a9)
B.ad=s(["\u0641\u0644\u0627\u0641\u064a","fluffy","\u0641\u0627\u064a\u0646 \u0643\u064a\u0631","fine care"],t.s)
B.T=s(["\u0641\u0627\u064a\u0646","fine"],t.s)
B.aI=new A.ak(B.ad,B.T)
B.a6=s(["\u0628\u064a\u062a\u064a","beyti","\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627","tropicana"],t.s)
B.X=s(["\u0627\u0644\u0645\u0631\u0627\u0639\u064a","almarai"],t.s)
B.aG=new A.ak(B.a6,B.X)
B.Y=s(["\u062f\u0648\u0645\u062a\u064a","domty"],t.s)
B.aA=new A.ak(B.h,B.Y)
B.aj=s(["\u0643\u0631\u0627\u0641\u062a","kraft"],t.s)
B.a7=s(["\u0647\u0627\u064a\u0646\u0632","heinz"],t.s)
B.aJ=new A.ak(B.aj,B.a7)
B.Z=s(["\u0627\u0644\u062f\u0631\u0647","\u062f\u0631\u0647","dorra","durra","\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648","seyidoglu"],t.s)
B.a8=s(["\u0634\u0648\u0645\u0627\u0646","shoman","shouman"],t.s)
B.ay=new A.ak(B.Z,B.a8)
B.ae=s(["\u0643\u0644\u0648\u0631\u0643\u0633","clorox","\u0642\u0648\u062f\u064a","goody","\u0647\u0627\u0631\u0641\u0633\u062a","harvest","\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632","\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627","americana","\u062c\u0647\u064a\u0646\u0647","juhayna","\u0644\u0645\u0627\u0631","lamar","\u0627\u0644\u0636\u062d\u064a","\u0643\u0627\u062f\u0628\u0648\u0631\u064a","cadbury","\u0627\u0648\u0631\u064a\u0648","oreo"],t.s)
B.az=new A.ak(B.ae,B.h)
B.al=s([B.aD,B.aB,B.aF,B.aE,B.aC,B.aH,B.aI,B.aG,B.aA,B.aJ,B.ay,B.az],A.a2("E<+brands,company(q<b>,q<b>)>"))
B.am=s(["\u0628\u062a\u062b\u0646\u064a","\u062c\u062d\u062e","\u062f\u0630","\u0631\u0632","\u0633\u0634","\u0635\u0636","\u0637\u0638","\u0639\u063a","\u0641\u0642"],t.s)
B.bj=new A.by(B.p,[],A.a2("by<b,b>"))
B.an=new A.by(B.p,[],A.a2("by<@,@>"))
B.aK=new A.b6([8,12,13,14],A.a2("b6<c>"))
B.ao={"\u0634\u0631\u0627\u0621":0,"\u0639\u0631\u0636":1,"\u0645\u0646":2,"\u0642\u0637\u0639\u0629":3,"\u0642\u0637\u0639":4,"\u0639\u0644\u0628\u0629":5,"\u0639\u0628\u0648\u0629":6,"\u0639\u062f\u062f":7,"\u0645\u0639":8,"\u0639\u0644\u0649":9,"\u0641\u064a":10,"\u0627\u0648":11,or:12,and:13,"\u0645\u0644":14,ml:15,"\u062c\u0631\u0627\u0645":16,"\u062c\u0645":17,g:18,gm:19,"\u0643\u064a\u0644\u0648":20,"\u0643\u062c\u0645":21,kg:22,"\u0627\u0633\u0646\u0627\u0646":23,"\u0623\u0633\u0646\u0627\u0646":24,"\u0633\u0646\u0627\u0646":25,"\u0645\u0639\u062c\u0648\u0646":26,"\u0641\u0631\u0634\u0627\u0629":27,"\u0639\u0646\u0627\u064a\u0629":28,"\u062d\u0631\u064a\u0645\u064a":29,"\u062d\u0631\u064a\u0645\u0649":30,"\u0631\u062c\u0627\u0644\u064a":31,"\u0631\u062c\u0627\u0644":32,"\u0646\u0633\u0627\u0626\u064a":33,"\u0646\u0633\u0627\u0626\u0649":34,"\u0628\u0646\u0627\u062a\u064a":35,"\u0627\u0637\u0641\u0627\u0644":36,"\u0623\u0637\u0641\u0627\u0644":37,"\u062c\u062f\u064a\u062f":38,"\u0642\u062f\u064a\u0645":39,"\u0634\u0643\u0644":40,"\u0627\u0648\u0646":41,"\u0623\u0648\u0646":42,on:43,"\u0645\u0632\u064a\u0644":44,"\u0639\u0631\u0642":45,"\u0645\u0646\u062a\u062c\u0627\u062a":46,"\u0645\u0646\u062a\u062c":47,"\u0635\u0646\u0641":48,"\u0627\u0635\u0646\u0627\u0641":49,"\u0623\u0635\u0646\u0627\u0641":50,"\u0628\u0627\u0631\u0643\u0648\u062f":51,"\u0628\u0627\u0631":52}
B.j=new A.an(B.ao,53,t.P)
B.ap={"\u0627\u0633\u0648\u0627\u0642":0,"\u0633\u0648\u0642":1,"\u0641\u062a\u062d":2,"\u0627\u0644\u0644\u0647":3,"\u0644\u0644\u062c\u0645\u0644\u0647":4,"\u0643\u0627\u0631\u0641\u0648\u0631":5,"\u0633\u0628\u064a\u0646\u0633":6,"\u0632\u0647\u0631\u0627\u0646":7,"\u0643\u0627\u0632\u064a\u0648\u0646":8,"\u0628\u064a\u0645":9,"\u0647\u0627\u064a\u0628\u0631":10,"\u0633\u0648\u0628\u0631":11,"\u0645\u0627\u0631\u0643\u062a":12,"\u0633\u0644\u0633\u0644\u0647":13,"\u0641\u0631\u0639":14,"\u0645\u0641\u0631\u0639":15,fathalla:16,fatha:17,gomla:18,carrefour:19,spinneys:20,store:21,branch:22,pos:23}
B.aL=new A.an(B.ap,24,t.P)
B.at={"\u0627":0,"\u0648":1,"\u064a":2}
B.aM=new A.an(B.at,3,t.P)
B.aq={"\u062a\u0631\u064a\u0632\u064a\u0645\u064a":0,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627":1,"\u0627\u0643\u0633":2,"\u0643\u0644\u064a\u0631":3,"\u0635\u0646\u0633\u064a\u0644\u0643":4,"\u062f\u0648\u0641":5,"\u0644\u0648\u0643\u0633":6,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a":7,"\u0633\u064a\u062c\u0646\u0627\u0644":8,"\u0641\u0627\u0632\u0644\u064a\u0646":9,"\u0643\u0644\u0648\u0633 \u0627\u0628":10,"\u0643\u0644\u0648\u0633\u0627\u0628":11,"\u0627\u0644\u0636\u062d\u0649":12,"\u0627\u0644\u0636\u062d\u064a":13,"\u0627\u0644\u0635\u062d\u064a":14,"\u0627\u0644\u0635\u062d\u0649":15,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":16,"\u0627\u0644\u0645\u0631\u0627\u0639\u0649":17,almarai:18,"\u0634\u0648\u0645\u0627\u0646":19,shoman:20,shouman:21,"\u0627\u0644\u062f\u0631\u0647":22,"\u0627\u0644\u062f\u0631\u0629":23,"\u062f\u0631\u0647":24,"\u062f\u0631\u0629":25,dorra:26,"\u0647\u0627\u064a\u0646\u0632":27,heinz:28,"\u0642\u0648\u062f\u064a":29,"\u0642\u0648\u062f\u0649":30,goody:31,"\u0647\u0627\u0631\u0641\u0633\u062a":32,harvest:33,"\u0643\u064a\u062a \u0643\u0627\u062a":34,"\u0643\u064a\u062a":35,kitkat:36,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f":37,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f":38,"nescafe gold":39,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647":40,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629":41,nescafe:42,"\u062c\u0648\u0644\u062f":43,gold:44,"\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648":45,cappuccino:46,"\u0627\u0633\u0628\u0631\u0633\u0648":47,espresso:48,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643":49,cerelac:50,"\u0627\u063326":51,"\u0627\u0633-26":52,s26:53,"s-26":54,"\u0628\u0631\u0648\u062c\u0631\u0633":55,"\u0628\u0631\u0648\u0645\u064a\u0644":56,"\u0646\u0633\u0643\u0648\u064a\u0643":57,nesquik:58,"\u0646\u0633\u062a\u0644\u0647":59,"\u0646\u0633\u062a\u0644\u0629":60,"\u0646\u0633\u0644\u0647":61,nestle:62}
B.n=new A.an(B.aq,63,t.P)
B.as={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631":3,"\u062c":4,g:5,gm:6,gr:7,grm:8,"\u0645\u0644":9,ml:10,"\u0644\u062a\u0631":11,l:12}
B.x=new A.an(B.as,13,t.P)
B.ar={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631\u0627":3,"\u062c\u0631":4,"\u062c":5,g:6,gm:7,gr:8,grm:9,"\u0645\u0644":10,ml:11,"\u0644\u062a\u0631":12,l:13}
B.y=new A.an(B.ar,14,t.P)
B.aw={"\u0642":0,"\u0642\u0637\u0639":1,"\u0642\u0637\u0639\u0647":2}
B.q=new A.an(B.aw,3,t.P)
B.z=new A.b6(["6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.r)
B.A=new A.b6(["6221155611154","6221155611093"],t.r)
B.ax={"\u0646\u0633\u062a\u0644\u0647":0,"\u0646\u0633\u062a\u0644\u0629":1,"\u0646\u0633\u0644\u0647":2,nestle:3,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631":4,unilever:5,"\u0627\u0644\u0636\u062d\u0649":6,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":7,almarai:8,"\u0647\u0627\u064a\u0646\u0632":9,heinz:10}
B.B=new A.an(B.ax,11,t.P)
B.au={"\u0645\u0635\u0631\u064a":0,"\u0645\u0635\u0631\u0649":1,"\u0641\u0627\u062e\u0631":2,"\u0645\u0645\u062a\u0627\u0632":3,"\u0633\u0627\u062f\u0629":4,"\u0633\u0627\u062f\u0647":5,"\u0637\u0628\u064a\u0639\u064a":6,"\u0637\u0628\u064a\u0639\u0649":7,"\u0627\u0635\u0644\u064a":8,"\u0627\u0635\u0644\u0649":9,"\u0646\u0642\u064a":10,"\u0646\u0642\u0649":11,"\u0639\u0627\u062f\u064a":12,"\u0639\u0627\u062f\u0649":13,"\u0627\u0628\u064a\u0636":14,"\u0628\u0644\u062f\u064a":15,"\u0628\u0644\u062f\u0649":16}
B.C=new A.an(B.au,17,t.P)
B.aN=new A.b6(["6221155611154","6221155611093","6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.r)
B.av={"\u0645\u064a\u0646\u064a":0,"\u0645\u064a\u0646\u064a\u0632":1}
B.aO=new A.an(B.av,2,t.P)
B.aP=A.aV("tO")
B.aQ=A.aV("tP")
B.aR=A.aV("p4")
B.aS=A.aV("p5")
B.aT=A.aV("p8")
B.aU=A.aV("p9")
B.aV=A.aV("pa")
B.aW=A.aV("k")
B.aX=A.aV("qk")
B.aY=A.aV("ql")
B.aZ=A.aV("qm")
B.b_=A.aV("qn")
B.b0=new A.Q(B.e,A.rK(),t.ek)
B.b1=new A.Q(B.e,A.rG(),A.a2("Q<aS(m,D,m,av,~(aS))>"))
B.b2=new A.Q(B.e,A.rO(),A.a2("Q<0^(1^)(m,D,m,0^(1^))<k?,k?>>"))
B.b3=new A.Q(B.e,A.rH(),A.a2("Q<aS(m,D,m,av,~())>"))
B.b4=new A.Q(B.e,A.rI(),A.a2("Q<am?(m,D,m,k,ah?)>"))
B.b5=new A.Q(B.e,A.rJ(),A.a2("Q<m(m,D,m,eb?,B<k?,k?>?)>"))
B.b6=new A.Q(B.e,A.rL(),A.a2("Q<~(m,D,m,b)>"))
B.b7=new A.Q(B.e,A.rN(),A.a2("Q<0^()(m,D,m,0^())<k?>>"))
B.b8=new A.Q(B.e,A.rP(),A.a2("Q<0^(m,D,m,0^())<k?>>"))
B.b9=new A.Q(B.e,A.rQ(),A.a2("Q<0^(m,D,m,0^(1^,2^),1^,2^)<k?,k?,k?>>"))
B.ba=new A.Q(B.e,A.rR(),A.a2("Q<0^(m,D,m,0^(1^),1^)<k?,k?>>"))
B.bb=new A.Q(B.e,A.rS(),A.a2("Q<~(m,D,m,~())>"))
B.bc=new A.Q(B.e,A.rM(),A.a2("Q<0^(1^,2^)(m,D,m,0^(1^,2^))<k?,k?,k?>>"))
B.bd=new A.ev(null,null,null,null,null,null,null,null,null,null,null,null,null)})();(function staticFields(){$.kj=null
$.aJ=A.f([],A.a2("E<k>"))
$.mI=null
$.fI=0
$.dY=A.ri()
$.mf=null
$.me=null
$.nM=null
$.nH=null
$.nQ=null
$.kO=null
$.kS=null
$.lX=null
$.kn=A.f([],A.a2("E<q<k>?>"))
$.ci=null
$.di=null
$.dj=null
$.lR=!1
$.N=B.e
$.ko=null
$.mL=A.tt()
$.fM=A.S(t.N,t.b)
$.hh=null
$.hV=function(){var s=t.N
return A.S(s,s)}()
$.ia=A.S(t.N,t.u)
$.la=function(){var s=t.N
return A.S(s,s)}()})();(function lazyInitializers(){var s=hunkHelpers.lazyFinal
s($,"tW","nY",()=>A.nL("_$dart_dartClosure"))
s($,"tV","l4",()=>A.nL("_$dart_dartClosure_dartJSInterop"))
s($,"un","oi",()=>A.f([new J.dH()],A.a2("E<cP>")))
s($,"u7","o4",()=>A.bc(A.k_({
toString:function(){return"$receiver$"}})))
s($,"u8","o5",()=>A.bc(A.k_({$method$:null,
toString:function(){return"$receiver$"}})))
s($,"u9","o6",()=>A.bc(A.k_(null)))
s($,"ua","o7",()=>A.bc(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"ud","oa",()=>A.bc(A.k_(void 0)))
s($,"ue","ob",()=>A.bc(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"uc","o9",()=>A.bc(A.n5(null)))
s($,"ub","o8",()=>A.bc(function(){try{null.$method$}catch(r){return r.message}}()))
s($,"ug","od",()=>A.bc(A.n5(void 0)))
s($,"uf","oc",()=>A.bc(function(){try{(void 0).$method$}catch(r){return r.message}}()))
s($,"uh","m3",()=>A.qo())
s($,"ui","oe",()=>{var r=t.z
return A.my(r,r)})
s($,"uk","l6",()=>A.m_(B.aW))
s($,"u5","l5",()=>{A.pq()
return $.fI})
s($,"ul","og",()=>Symbol("jsBoxedDartObjectProperty"))
s($,"ut","on",()=>{var r="\u0643\u064a\u062a \u0643\u0627\u062a (KitKat)",q="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f (Nescafe Gold)",p="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 (Nescafe)",o="\u0633\u064a\u0631\u064a\u0644\u0627\u0643 (Cerelac)",n="\u0646\u0633\u0643\u0648\u064a\u0643 (Nesquik)",m="\u062f\u064a\u0641\u0627\u062a\u0648\u0644 (Divatol)",l="\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643 (Maxel Magic)",k="\u0641\u0644\u0641\u064a\u062a\u0627 (Velveta)",j="\u0633\u064a\u062f \u0645\u0646\u0638\u0641 (Speed / Sayed)",i="\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633 (Super Max)",h="\u0643\u0644\u0648\u0633 \u0627\u0628 (Closeup)",g="\u0631\u064a\u0643\u0633\u0648\u0646\u0627 (Rexona)",f="\u0635\u0627\u0646\u0633\u064a\u0644\u0643 (Sunsilk)",e="\u062a\u0631\u064a\u0632\u064a\u0645\u064a (Tresemme)",d="\u0644\u0627\u064a\u0641 \u0628\u0648\u064a (Lifebuoy)",c="\u062a\u0648\u064a\u0646\u0643\u064a\u0632 (Twinkies)",b="\u0628\u064a\u0643 \u0631\u0648\u0644\u0632 (Bake Rolz)",a="\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633 (Bake Stix)",a0="\u0628\u0627\u0645\u0628\u0631\u0632 (Pampers)",a1="\u0628\u0627\u0646\u062a\u064a\u0646 (Pantene)",a2="\u0647\u064a\u062f \u0622\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632 (Head & Shoulders)",a3="\u062c\u064a\u0644\u064a\u062a (Gillette)",a4="\u0623\u0648\u0631\u0627\u0644 \u0628\u064a (Oral-B)",a5="\u0627\u0644\u0645\u0644\u0643\u0629 (El Maleka)",a6="\u0627\u0644\u0645\u0637\u0628\u062e (El Matbakh)",a7="\u0645\u0643\u0631\u0648\u0646\u062a\u0648 (Macaronto)",a8="\u0628\u064a\u0628\u064a \u0641\u0627\u064a\u0646 (Baby Fine)",a9="\u0641\u0627\u064a\u0646 \u0643\u064a\u0631 (Fine Care)",b0="\u0627\u0644\u0645\u0631\u0627\u0639\u064a (Almarai)",b1="\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627 (Tropicana)",b2="\u062f\u0648\u0645\u062a\u064a \u0628\u0644\u0633 (Domty Plus)",b3="\u062f\u0648\u0645\u062a\u064a \u0633\u0627\u0646\u062f\u0648\u062a\u0634 (Domty Sandwich)",b4="\u0627\u0644\u062f\u0631\u0629 (Al-Durra)",b5="\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648 (Seyidoglu)",b6=t.s
return A.ap(["\u0646\u0633\u062a\u0644\u0647",A.f([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"nestle",A.f([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"\u0627\u062f\u0643\u0648",A.f(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"adco",A.f(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631",A.f(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"unilever",A.f(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"\u0625\u064a\u062f\u064a\u062a\u0627",A.f(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"edita",A.f(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"\u0628\u0631\u0648\u0643\u062a\u0631",A.f(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"p&g",A.f(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"\u0635\u0627\u0641\u0648\u0644\u0627",A.f(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"savola",A.f(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"\u0641\u0627\u064a\u0646",A.f(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"fine",A.f(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"\u0627\u0644\u0645\u0631\u0627\u0639\u064a",A.f([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"almarai",A.f([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"\u062f\u0648\u0645\u062a\u064a",A.f(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"domty",A.f(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"\u0647\u0627\u064a\u0646\u0632",A.f(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"heinz",A.f(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"\u0634\u0648\u0645\u0627\u0646",A.f(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"shoman",A.f(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"\u0627\u0644\u062f\u0631\u0629",A.f([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6),"dorra",A.f([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6)],t.N,t.h)})
s($,"u1","o1",()=>A.e("(\\d{2,4})\\s*(\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml|\u062c\u0631\u0627\u0645|g|\u0644\u062a\u0631|l)\\b",!0,!1))
s($,"u2","o2",()=>A.e("\\b(1000|900|750|700|650|600|550|450|400|360|350|250|220|200|190|180|150)\\b",!0,!1))
s($,"u0","m2",()=>new A.k())
s($,"tY","o_",()=>A.e("^(\\d+)[.,](\\d{2})$",!0,!1))
s($,"tZ","o0",()=>A.e("^\\d{4,7}$",!0,!1))
s($,"tX","nZ",()=>A.e("^(.*[^\\d.,\\s])\\s*?(\\d+)(?:[.,](\\d{2}))?$",!0,!1))
s($,"tT","a0",()=>A.e("\\d",!0,!1))
s($,"tQ","nV",()=>A.e("\\d+(?:\\.\\d+)?",!0,!1))
s($,"tU","nX",()=>A.e("^(\\d+(?:\\.\\d+)?)([^\\d.]*)$",!0,!1))
s($,"tR","nW",()=>A.e("^\\d+$",!0,!1))
s($,"tS","m1",()=>A.e("\\d\\s*\u0642\\s*\\+",!0,!1))
s($,"uo","oj",()=>{var r,q,p=t.S
p=A.S(p,p)
for(r=0;r<9;)for(q=A.mt(B.am[r]),q=q.gu(q),++r;q.l();)p.q(0,q.gn(),r)
return p})
s($,"um","oh",()=>A.e("^(\\d+)([^\\d]*)$",!0,!1))
s($,"us","co",()=>{var r=A.mt("\u0627\u0648\u064a\u0647")
return r.dQ(r)})
s($,"up","ok",()=>A.e("([0-9\u0660-\u0669]\\s*(?:\u0642|\u0642\u0637\u0639|\u0642\u0637\u0639\u0629|\u0642\u0637\u0639\u0647))\\s+[1-9\u0661-\u0669]\\s*$",!0,!1))
s($,"u3","o3",()=>A.e("\\p{L}",!0,!0))
s($,"ur","om",()=>A.e("^\\d{12}$",!0,!1))
s($,"uj","of",()=>A.e("^\\d{13}$",!0,!1))
s($,"uq","ol",()=>A.e("(?:^|\\s)(\\d{1,2}):(\\d{2})(?::\\d{2})?\\s*(am|pm|a\\.m\\.|p\\.m\\.|\u0635|\u0645)?$",!0,!1))})();(function nativeSupport(){!function(){var s=function(a){var m={}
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
hunkHelpers.setOrUpdateInterceptorsByTag({ArrayBuffer:A.c2,SharedArrayBuffer:A.c2,ArrayBufferView:A.cF,DataView:A.dM,Float32Array:A.dN,Float64Array:A.dO,Int16Array:A.dP,Int32Array:A.dQ,Int8Array:A.dR,Uint16Array:A.dS,Uint32Array:A.dT,Uint8ClampedArray:A.cG,CanvasPixelArray:A.cG,Uint8Array:A.dU})
hunkHelpers.setOrUpdateLeafTags({ArrayBuffer:true,SharedArrayBuffer:true,ArrayBufferView:false,DataView:true,Float32Array:true,Float64Array:true,Int16Array:true,Int32Array:true,Int8Array:true,Uint16Array:true,Uint32Array:true,Uint8ClampedArray:true,CanvasPixelArray:true,Uint8Array:false})
A.c3.$nativeSuperclassTag="ArrayBufferView"
A.d0.$nativeSuperclassTag="ArrayBufferView"
A.d1.$nativeSuperclassTag="ArrayBufferView"
A.cD.$nativeSuperclassTag="ArrayBufferView"
A.d2.$nativeSuperclassTag="ArrayBufferView"
A.d3.$nativeSuperclassTag="ArrayBufferView"
A.cE.$nativeSuperclassTag="ArrayBufferView"})()
Function.prototype.$0=function(){return this()}
Function.prototype.$1=function(a){return this(a)}
Function.prototype.$2=function(a,b){return this(a,b)}
Function.prototype.$3$1=function(a){return this(a)}
Function.prototype.$2$1=function(a){return this(a)}
Function.prototype.$1$1=function(a){return this(a)}
Function.prototype.$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$2$2=function(a,b){return this(a,b)}
Function.prototype.$1$0=function(){return this()}
Function.prototype.$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$3$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$2$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$6=function(a,b,c,d,e,f){return this(a,b,c,d,e,f)}
Function.prototype.$2$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$1$2=function(a,b){return this(a,b)}
convertAllToFastObject(w)
convertToFastObject($);(function(a){if(typeof document==="undefined"){a(null)
return}if(typeof document.currentScript!="undefined"){a(document.currentScript)
return}var s=document.scripts
function onLoad(b){for(var q=0;q<s.length;++q){s[q].removeEventListener("load",onLoad,false)}a(b.target)}for(var r=0;r<s.length;++r){s[r].addEventListener("load",onLoad,false)}})(function(a){v.currentScript=a
var s=A.tl
if(typeof dartMainRunner==="function"){dartMainRunner(s,[])}else{s([])}})})()