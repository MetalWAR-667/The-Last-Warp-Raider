/*================================
=         Chromium Portal        =
=         Author: Jaenam         =
================================*/
// Date:    2025-11-08
// License: Creative Commons (CC BY-NC-SA 4.0)

// Thanks to @diatribes for the electric plasma :D

void mainImage( out vec4 O, vec2 I )
{
    float i,d,s,m,t = iTime*.8;
    vec3 p,q,z,k;
    vec4 c = vec4(1,2,3,0);

    for(O*=i; i++<1e2;O+=sin(.1*c+i*.4)/s + c*.05/m)
    
        z = normalize(vec3(I+I, 0) - iResolution.xyy),
        p = d*z, 
        m = length(abs(z.xy)+sin(t+t)+.01*length(p-z)),
        
        q=abs(z), k=q/=max(q.x,q.y),
        q.z+=t, p.z-=t,
        
        d+=s=.012+.07*abs(mix(cos(dot(sin(round(p/.9)).yzx,cos(ceil(q/.3)))),length(k),.1)-i/1e2);   
                      
    O=tanh(O*O*abs(c/dot(cos(t+p),vec3(5)))/8e4);
     
}

/* Twigl Version

https://x.com/Jaenam97/status/1987266428215697580?s=20

*/