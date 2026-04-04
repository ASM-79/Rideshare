(()=>{var e={};e.id=702,e.ids=[702],e.modules={7849:e=>{"use strict";e.exports=require("next/dist/client/components/action-async-storage.external")},2934:e=>{"use strict";e.exports=require("next/dist/client/components/action-async-storage.external.js")},5403:e=>{"use strict";e.exports=require("next/dist/client/components/request-async-storage.external")},4580:e=>{"use strict";e.exports=require("next/dist/client/components/request-async-storage.external.js")},4749:e=>{"use strict";e.exports=require("next/dist/client/components/static-generation-async-storage.external")},5869:e=>{"use strict";e.exports=require("next/dist/client/components/static-generation-async-storage.external.js")},399:e=>{"use strict";e.exports=require("next/dist/compiled/next-server/app-page.runtime.prod.js")},4300:e=>{"use strict";e.exports=require("buffer")},6113:e=>{"use strict";e.exports=require("crypto")},1915:(e,t,r)=>{"use strict";r.r(t),r.d(t,{GlobalError:()=>i.a,__next_app__:()=>p,originalPathname:()=>c,pages:()=>u,routeModule:()=>m,tree:()=>l}),r(8256),r(1872),r(7905),r(5866);var s=r(3191),a=r(8716),n=r(7922),i=r.n(n),d=r(5231),o={};for(let e in d)0>["default","tree","pages","GlobalError","originalPathname","__next_app__","routeModule"].indexOf(e)&&(o[e]=()=>d[e]);r.d(t,o);let l=["",{children:["dashboard",{children:["__PAGE__",{},{page:[()=>Promise.resolve().then(r.bind(r,8256)),"/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/dashboard/page.tsx"]}]},{layout:[()=>Promise.resolve().then(r.bind(r,1872)),"/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/dashboard/layout.tsx"]}]},{layout:[()=>Promise.resolve().then(r.bind(r,7905)),"/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/layout.tsx"],"not-found":[()=>Promise.resolve().then(r.t.bind(r,5866,23)),"next/dist/client/components/not-found-error"]}],u=["/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/dashboard/page.tsx"],c="/dashboard/page",p={require:r,loadChunk:()=>Promise.resolve()},m=new s.AppPageRouteModule({definition:{kind:a.x.APP_PAGE,page:"/dashboard/page",pathname:"/dashboard",bundlePath:"",filename:"",appPaths:[]},userland:{loaderTree:l}})},1395:(e,t,r)=>{Promise.resolve().then(r.t.bind(r,2994,23)),Promise.resolve().then(r.t.bind(r,6114,23)),Promise.resolve().then(r.t.bind(r,9727,23)),Promise.resolve().then(r.t.bind(r,9671,23)),Promise.resolve().then(r.t.bind(r,1868,23)),Promise.resolve().then(r.t.bind(r,4759,23))},9749:(e,t,r)=>{Promise.resolve().then(r.bind(r,4148))},8903:(e,t,r)=>{Promise.resolve().then(r.bind(r,6747))},4449:(e,t,r)=>{Promise.resolve().then(r.bind(r,8759)),Promise.resolve().then(r.bind(r,998))},4148:(e,t,r)=>{"use strict";r.d(t,{default:()=>i});var s=r(326);r(7577);var a=r(7960);let n={Auth:{Cognito:{userPoolId:"us-east-1_r10oPQX7k",userPoolClientId:"2lbkh0uqbqfbhikhattsollp41",identityPoolId:"us-east-1:723a557d-9be5-4f47-9de9-0d3a902c1c3e"}},API:{GraphQL:{endpoint:"https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql",region:"us-east-1",defaultAuthMode:"userPool"}}};function i({children:e}){return a.V.configure(n),s.jsx(s.Fragment,{children:e})}},6747:(e,t,r)=>{"use strict";r.r(t),r.d(t,{default:()=>o});var s=r(326),a=r(7577),n=r(8069);let i={green:"bg-green-900/40 border-green-700 text-green-400",yellow:"bg-yellow-900/40 border-yellow-700 text-yellow-400",blue:"bg-blue-900/40 border-blue-700 text-blue-400",purple:"bg-purple-900/40 border-purple-700 text-purple-400",gray:"bg-gray-800 border-gray-700 text-gray-300"};function d({label:e,value:t,color:r="gray"}){return(0,s.jsxs)("div",{className:`rounded-xl border p-6 ${i[r]}`,children:[s.jsx("p",{className:"text-sm font-medium text-gray-400",children:e}),s.jsx("p",{className:`mt-2 text-4xl font-bold ${i[r].split(" ")[2]}`,children:t})]})}function o(){let[e,t]=(0,a.useState)(null),[r,i]=(0,a.useState)(""),[o,l]=(0,a.useState)(null),u=(0,a.useCallback)(async()=>{try{let e=await (0,n.aX)();t(e),l(new Date),i("")}catch(e){i(e instanceof Error?e.message:"Failed to fetch stats")}},[]);return(0,s.jsxs)("div",{children:[(0,s.jsxs)("div",{className:"mb-6 flex items-center justify-between",children:[(0,s.jsxs)("div",{children:[s.jsx("h1",{className:"text-2xl font-bold text-white",children:"Overview"}),o&&(0,s.jsxs)("p",{className:"mt-1 text-xs text-gray-500",children:["Last updated: ",o.toLocaleTimeString()," \xb7 auto-refreshes every 10 s"]})]}),s.jsx("button",{onClick:u,className:"rounded-lg border border-gray-700 bg-gray-800 px-4 py-2 text-xs text-gray-300 hover:bg-gray-700 transition-colors",children:"Refresh"})]}),r&&s.jsx("div",{className:"mb-4 rounded-lg border border-red-700 bg-red-900/30 px-4 py-3 text-sm text-red-400",children:r}),!e&&!r&&s.jsx("div",{className:"text-sm text-gray-500",children:"Loading stats…"}),e&&(0,s.jsxs)("div",{className:"grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4",children:[s.jsx(d,{label:"Active Rides",value:e.activeRides,color:"green"}),s.jsx(d,{label:"Online Drivers",value:e.onlineDrivers,color:"blue"}),s.jsx(d,{label:"Pending Requests",value:e.pendingRequests,color:"yellow"}),s.jsx(d,{label:"Scheduled Routes",value:e.scheduledRoutes,color:"purple"})]})]})}},8759:(e,t,r)=>{"use strict";r.d(t,{default:()=>i});var s=r(326),a=r(7577),n=r(5047);function i({children:e}){(0,n.useRouter)();let[t,r]=(0,a.useState)(!0);return t?s.jsx("div",{className:"flex h-screen items-center justify-center bg-gray-950",children:s.jsx("div",{className:"text-gray-400 text-sm",children:"Checking session…"})}):s.jsx(s.Fragment,{children:e})}},998:(e,t,r)=>{"use strict";r.d(t,{default:()=>o});var s=r(326),a=r(434),n=r(5047),i=r(5150);let d=[{href:"/dashboard",label:"Overview",icon:"◉"},{href:"/dashboard/rides",label:"Rides",icon:"\uD83D\uDE97"},{href:"/dashboard/requests",label:"Ride Requests",icon:"\uD83D\uDCCB"},{href:"/dashboard/drivers",label:"Drivers",icon:"\uD83D\uDC64"},{href:"/dashboard/riders",label:"Riders",icon:"\uD83E\uDDD1"},{href:"/dashboard/simulate",label:"Simulate",icon:"⚡"}];function o(){let e=(0,n.usePathname)(),t=(0,n.useRouter)();async function r(){await (0,i.w)(),t.replace("/login")}return(0,s.jsxs)("aside",{className:"flex h-screen w-56 flex-col bg-gray-900 text-white flex-shrink-0",children:[(0,s.jsxs)("div",{className:"px-6 py-5 border-b border-gray-700",children:[s.jsx("span",{className:"text-lg font-bold tracking-wide",children:"RideShare"}),s.jsx("span",{className:"ml-2 text-xs text-gray-400 uppercase tracking-widest",children:"Admin"})]}),s.jsx("nav",{className:"flex-1 overflow-y-auto px-3 py-4 space-y-1",children:d.map(t=>{let r="/dashboard"===t.href?"/dashboard"===e:e.startsWith(t.href);return(0,s.jsxs)(a.default,{href:t.href,className:`flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors ${r?"bg-indigo-600 text-white":"text-gray-300 hover:bg-gray-800 hover:text-white"}`,children:[s.jsx("span",{className:"text-base",children:t.icon}),t.label]},t.href)})}),s.jsx("div",{className:"border-t border-gray-700 px-3 py-4",children:(0,s.jsxs)("button",{onClick:r,className:"w-full flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-gray-300 hover:bg-gray-800 hover:text-white transition-colors",children:[s.jsx("span",{className:"text-base",children:"→"}),"Sign Out"]})})]})}},8069:(e,t,r)=>{"use strict";r.d(t,{Io:()=>k,Qv:()=>g,RA:()=>A,Rt:()=>b,aX:()=>P,cV:()=>y,fy:()=>h,h8:()=>j,ib:()=>x,ot:()=>m,r4:()=>f,xz:()=>R});var s=r(1649);async function a(e,t){let r=await (0,s.y)(),a=r.tokens?.idToken?.toString();return(await fetch("https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql",{method:"POST",headers:{"Content-Type":"application/json",Authorization:a??""},body:JSON.stringify({query:e,variables:t})})).json()}let n=`
  query ListRides($limit: Int, $nextToken: String) {
    listRides(limit: $limit, nextToken: $nextToken) {
      items {
        id
        status
        riderId
        driverId
        originAddress
        destAddress
        createdAt
        updatedAt
      }
      nextToken
    }
  }
`,i=`
  query ListRideRequests($limit: Int, $nextToken: String) {
    listRideRequests(limit: $limit, nextToken: $nextToken) {
      items {
        id
        status
        riderId
        originAddress
        destAddress
        createdAt
        updatedAt
      }
      nextToken
    }
  }
`,d=`
  query ListUsers($filter: ModelUserFilterInput, $limit: Int, $nextToken: String) {
    listUsers(filter: $filter, limit: $limit, nextToken: $nextToken) {
      items {
        id
        name
        email
        role
        createdAt
      }
      nextToken
    }
  }
`,o=`
  query ListDriverRoutes($limit: Int, $nextToken: String) {
    listDriverRoutes(limit: $limit, nextToken: $nextToken) {
      items {
        id
        driverId
        startAddress
        destAddress
        startTime
        endTime
        timeFreedomMinutes
        createdAt
      }
      nextToken
    }
  }
`,l=`
  mutation CreateUser($input: CreateUserInput!) {
    createUser(input: $input) {
      id
      name
      email
      role
      createdAt
    }
  }
`,u=`
  mutation CreateRideRequest($input: CreateRideRequestInput!) {
    createRideRequest(input: $input) {
      id
      status
      riderId
      originAddress
      destAddress
      createdAt
    }
  }
`,c=`
  mutation CreateDriverRoute($input: CreateDriverRouteInput!) {
    createDriverRoute(input: $input) {
      id
      driverId
      startAddress
      destAddress
      startTime
      endTime
      timeFreedomMinutes
    }
  }
`;async function p(e,t,r={}){let s=[],n=null;do{let i={limit:100,...r};n&&(i.nextToken=n);let d=await a(e,i),o=d.data?.[t];o?.items&&s.push(...o.items),n=o?.nextToken??null}while(n);return s}async function m(){return p(n,"listRides")}async function h(){return p(i,"listRideRequests")}async function x(){return p(d,"listUsers",{filter:{role:{eq:"RIDER"}}})}async function g(){return p(d,"listUsers",{filter:{role:{eq:"DRIVER"}}})}async function b(){return p(o,"listDriverRoutes")}async function f(e){let t=await a(l,{input:e}),r=t.data?.createUser;if(!r)throw Error(t.errors?.[0]?.message??"createUser failed");return r}async function y(e){let t=await a(u,{input:e}),r=t.data?.createRideRequest;if(!r)throw Error(t.errors?.[0]?.message??"createRideRequest failed");return r}async function R(e){let t=await a(c,{input:e}),r=t.data?.createDriverRoute;if(!r)throw Error(t.errors?.[0]?.message??"createDriverRoute failed");return r}let v=`
  mutation DeleteUser($input: DeleteUserInput!) {
    deleteUser(input: $input) { id }
  }
`,D=`
  mutation DeleteRideRequest($input: DeleteRideRequestInput!) {
    deleteRideRequest(input: $input) { id }
  }
`,w=`
  mutation DeleteDriverRoute($input: DeleteDriverRouteInput!) {
    deleteDriverRoute(input: $input) { id }
  }
`;async function j(e){await a(v,{input:{id:e}})}async function A(e){await a(D,{input:{id:e}})}async function k(e){await a(w,{input:{id:e}})}async function P(){let[e,t,r,s]=await Promise.all([m(),h(),g(),b()]),a=new Set(["MATCHED","DRIVER_EN_ROUTE","IN_PROGRESS"]),n=e.filter(e=>a.has(e.status)).length,i=t.filter(e=>"REQUESTED"===e.status).length;return{activeRides:n,onlineDrivers:r.length,pendingRequests:i,scheduledRoutes:s.length}}},1872:(e,t,r)=>{"use strict";r.r(t),r.d(t,{default:()=>m});var s=r(9510),a=r(8570);let n=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/Sidebar.tsx`),{__esModule:i,$$typeof:d}=n;n.default;let o=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/Sidebar.tsx#default`),l=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/AuthGuard.tsx`),{__esModule:u,$$typeof:c}=l;l.default;let p=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/AuthGuard.tsx#default`);function m({children:e}){return s.jsx(p,{children:(0,s.jsxs)("div",{className:"flex h-screen overflow-hidden",children:[s.jsx(o,{}),s.jsx("main",{className:"flex-1 overflow-y-auto bg-gray-950 p-6",children:e})]})})}},8256:(e,t,r)=>{"use strict";r.r(t),r.d(t,{$$typeof:()=>i,__esModule:()=>n,default:()=>d});var s=r(8570);let a=(0,s.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/dashboard/page.tsx`),{__esModule:n,$$typeof:i}=a;a.default;let d=(0,s.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/dashboard/page.tsx#default`)},7905:(e,t,r)=>{"use strict";r.r(t),r.d(t,{default:()=>u,metadata:()=>l});var s=r(9510);r(5023);var a=r(8570);let n=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/AmplifyProvider.tsx`),{__esModule:i,$$typeof:d}=n;n.default;let o=(0,a.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/AmplifyProvider.tsx#default`),l={title:"RideShare Admin",description:"Admin dashboard for RideShare"};function u({children:e}){return s.jsx("html",{lang:"en",children:s.jsx("body",{className:"bg-gray-950 text-white antialiased",children:s.jsx(o,{children:e})})})}},5023:()=>{}};var t=require("../../webpack-runtime.js");t.C(e);var r=e=>t(t.s=e),s=t.X(0,[965,803],()=>r(1915));module.exports=s})();