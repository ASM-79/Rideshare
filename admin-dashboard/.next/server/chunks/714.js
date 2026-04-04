exports.id=714,exports.ids=[714],exports.modules={1395:(e,t,r)=>{Promise.resolve().then(r.t.bind(r,2994,23)),Promise.resolve().then(r.t.bind(r,6114,23)),Promise.resolve().then(r.t.bind(r,9727,23)),Promise.resolve().then(r.t.bind(r,9671,23)),Promise.resolve().then(r.t.bind(r,1868,23)),Promise.resolve().then(r.t.bind(r,4759,23))},9749:(e,t,r)=>{Promise.resolve().then(r.bind(r,4148))},4449:(e,t,r)=>{Promise.resolve().then(r.bind(r,8759)),Promise.resolve().then(r.bind(r,998))},4148:(e,t,r)=>{"use strict";r.d(t,{default:()=>a});var s=r(326);r(7577);var i=r(7960);let n={Auth:{Cognito:{userPoolId:"us-east-1_r10oPQX7k",userPoolClientId:"2lbkh0uqbqfbhikhattsollp41",identityPoolId:"us-east-1:723a557d-9be5-4f47-9de9-0d3a902c1c3e"}},API:{GraphQL:{endpoint:"https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql",region:"us-east-1",defaultAuthMode:"userPool"}}};function a({children:e}){return i.V.configure(n),s.jsx(s.Fragment,{children:e})}},8759:(e,t,r)=>{"use strict";r.d(t,{default:()=>a});var s=r(326),i=r(7577),n=r(5047);function a({children:e}){(0,n.useRouter)();let[t,r]=(0,i.useState)(!0);return t?s.jsx("div",{className:"flex h-screen items-center justify-center bg-gray-950",children:s.jsx("div",{className:"text-gray-400 text-sm",children:"Checking session…"})}):s.jsx(s.Fragment,{children:e})}},282:(e,t,r)=>{"use strict";r.d(t,{O:()=>i,Z:()=>n});var s=r(326);function i({status:e}){let t=e?.toUpperCase()??"",r="bg-gray-700 text-gray-300";return["MATCHED","IN_PROGRESS","COMPLETED","DRIVER_EN_ROUTE"].includes(t)?r="bg-green-900/60 text-green-400":["REQUESTED","PENDING"].includes(t)?r="bg-yellow-900/60 text-yellow-400":["CANCELLED","CANCELED","FAILED"].includes(t)?r="bg-red-900/60 text-red-400":["SCHEDULED","ACTIVE"].includes(t)&&(r="bg-blue-900/60 text-blue-400"),s.jsx("span",{className:`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold uppercase ${r}`,children:e})}function n({columns:e,data:t,keyField:r,emptyMessage:i="No records found."}){return 0===t.length?s.jsx("div",{className:"rounded-xl border border-gray-700 bg-gray-800 p-8 text-center text-sm text-gray-500",children:i}):s.jsx("div",{className:"overflow-x-auto rounded-xl border border-gray-700",children:(0,s.jsxs)("table",{className:"min-w-full divide-y divide-gray-700",children:[s.jsx("thead",{className:"bg-gray-800",children:s.jsx("tr",{children:e.map(e=>s.jsx("th",{className:"px-4 py-3 text-left text-xs font-semibold uppercase tracking-wider text-gray-400",children:e.label},e.key))})}),s.jsx("tbody",{className:"divide-y divide-gray-700 bg-gray-900",children:t.map(t=>s.jsx("tr",{className:"hover:bg-gray-800 transition-colors",children:e.map(e=>s.jsx("td",{className:"whitespace-nowrap px-4 py-3 text-sm text-gray-300",children:e.render?e.render(t):String(t[e.key]??"—")},e.key))},String(t[r])))})]})})}},998:(e,t,r)=>{"use strict";r.d(t,{default:()=>l});var s=r(326),i=r(434),n=r(5047),a=r(5150);let d=[{href:"/dashboard",label:"Overview",icon:"◉"},{href:"/dashboard/rides",label:"Rides",icon:"\uD83D\uDE97"},{href:"/dashboard/requests",label:"Ride Requests",icon:"\uD83D\uDCCB"},{href:"/dashboard/drivers",label:"Drivers",icon:"\uD83D\uDC64"},{href:"/dashboard/riders",label:"Riders",icon:"\uD83E\uDDD1"},{href:"/dashboard/simulate",label:"Simulate",icon:"⚡"}];function l(){let e=(0,n.usePathname)(),t=(0,n.useRouter)();async function r(){await (0,a.w)(),t.replace("/login")}return(0,s.jsxs)("aside",{className:"flex h-screen w-56 flex-col bg-gray-900 text-white flex-shrink-0",children:[(0,s.jsxs)("div",{className:"px-6 py-5 border-b border-gray-700",children:[s.jsx("span",{className:"text-lg font-bold tracking-wide",children:"RideShare"}),s.jsx("span",{className:"ml-2 text-xs text-gray-400 uppercase tracking-widest",children:"Admin"})]}),s.jsx("nav",{className:"flex-1 overflow-y-auto px-3 py-4 space-y-1",children:d.map(t=>{let r="/dashboard"===t.href?"/dashboard"===e:e.startsWith(t.href);return(0,s.jsxs)(i.default,{href:t.href,className:`flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors ${r?"bg-indigo-600 text-white":"text-gray-300 hover:bg-gray-800 hover:text-white"}`,children:[s.jsx("span",{className:"text-base",children:t.icon}),t.label]},t.href)})}),s.jsx("div",{className:"border-t border-gray-700 px-3 py-4",children:(0,s.jsxs)("button",{onClick:r,className:"w-full flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-gray-300 hover:bg-gray-800 hover:text-white transition-colors",children:[s.jsx("span",{className:"text-base",children:"→"}),"Sign Out"]})})]})}},8069:(e,t,r)=>{"use strict";r.d(t,{Io:()=>k,Qv:()=>f,RA:()=>A,Rt:()=>g,aX:()=>I,cV:()=>b,fy:()=>x,h8:()=>w,ib:()=>p,ot:()=>h,r4:()=>y,xz:()=>R});var s=r(1649);async function i(e,t){let r=await (0,s.y)(),i=r.tokens?.idToken?.toString();return(await fetch("https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql",{method:"POST",headers:{"Content-Type":"application/json",Authorization:i??""},body:JSON.stringify({query:e,variables:t})})).json()}let n=`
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
`,a=`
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
`,l=`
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
`,o=`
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
`;async function m(e,t,r={}){let s=[],n=null;do{let a={limit:100,...r};n&&(a.nextToken=n);let d=await i(e,a),l=d.data?.[t];l?.items&&s.push(...l.items),n=l?.nextToken??null}while(n);return s}async function h(){return m(n,"listRides")}async function x(){return m(a,"listRideRequests")}async function p(){return m(d,"listUsers",{filter:{role:{eq:"RIDER"}}})}async function f(){return m(d,"listUsers",{filter:{role:{eq:"DRIVER"}}})}async function g(){return m(l,"listDriverRoutes")}async function y(e){let t=await i(o,{input:e}),r=t.data?.createUser;if(!r)throw Error(t.errors?.[0]?.message??"createUser failed");return r}async function b(e){let t=await i(u,{input:e}),r=t.data?.createRideRequest;if(!r)throw Error(t.errors?.[0]?.message??"createRideRequest failed");return r}async function R(e){let t=await i(c,{input:e}),r=t.data?.createDriverRoute;if(!r)throw Error(t.errors?.[0]?.message??"createDriverRoute failed");return r}let v=`
  mutation DeleteUser($input: DeleteUserInput!) {
    deleteUser(input: $input) { id }
  }
`,D=`
  mutation DeleteRideRequest($input: DeleteRideRequestInput!) {
    deleteRideRequest(input: $input) { id }
  }
`,E=`
  mutation DeleteDriverRoute($input: DeleteDriverRouteInput!) {
    deleteDriverRoute(input: $input) { id }
  }
`;async function w(e){await i(v,{input:{id:e}})}async function A(e){await i(D,{input:{id:e}})}async function k(e){await i(E,{input:{id:e}})}async function I(){let[e,t,r,s]=await Promise.all([h(),x(),f(),g()]),i=new Set(["MATCHED","DRIVER_EN_ROUTE","IN_PROGRESS"]),n=e.filter(e=>i.has(e.status)).length,a=t.filter(e=>"REQUESTED"===e.status).length;return{activeRides:n,onlineDrivers:r.length,pendingRequests:a,scheduledRoutes:s.length}}},1872:(e,t,r)=>{"use strict";r.r(t),r.d(t,{default:()=>h});var s=r(9510),i=r(8570);let n=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/Sidebar.tsx`),{__esModule:a,$$typeof:d}=n;n.default;let l=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/Sidebar.tsx#default`),o=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/AuthGuard.tsx`),{__esModule:u,$$typeof:c}=o;o.default;let m=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/components/AuthGuard.tsx#default`);function h({children:e}){return s.jsx(m,{children:(0,s.jsxs)("div",{className:"flex h-screen overflow-hidden",children:[s.jsx(l,{}),s.jsx("main",{className:"flex-1 overflow-y-auto bg-gray-950 p-6",children:e})]})})}},7905:(e,t,r)=>{"use strict";r.r(t),r.d(t,{default:()=>u,metadata:()=>o});var s=r(9510);r(5023);var i=r(8570);let n=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/AmplifyProvider.tsx`),{__esModule:a,$$typeof:d}=n;n.default;let l=(0,i.createProxy)(String.raw`/Users/themagendrans/Desktop/RIDESHARE/admin-dashboard/src/app/AmplifyProvider.tsx#default`),o={title:"RideShare Admin",description:"Admin dashboard for RideShare"};function u({children:e}){return s.jsx("html",{lang:"en",children:s.jsx("body",{className:"bg-gray-950 text-white antialiased",children:s.jsx(l,{children:e})})})}},5023:()=>{}};