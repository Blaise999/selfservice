export const origin='https://selfservice-nine.vercel.app';
export const workspaceUrl=origin+'/dashboard';
export const receptionUrl=origin+'/desk';
export const SPLASH_HOLD_MS=450;
export const SPLASH_FADE_MS=150;
export function launchTarget(path='/index.html'){return path==='/reception.html'?receptionUrl:workspaceUrl;}
