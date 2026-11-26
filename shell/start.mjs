import {launchTarget} from './routes.mjs';
const retry=document.querySelector('#retry'),status=document.querySelector('#status');
function open(){status.textContent='Opening your workspace…';window.location.replace(launchTarget())}
retry.addEventListener('click',open);
setTimeout(open,750);
setTimeout(()=>{retry.hidden=false;status.textContent='If your workspace has not opened, try again.'},6500);
