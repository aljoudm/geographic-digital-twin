// Run in the page made by viewer_colour_page.m (browser console or the preview pane). Returns, for each of the 12 known patches,
// the colour that really reaches the screen, and the largest difference. Needs WebGL.
(function(){
  var V=window.__viewer, cam=V.camera, THREE_=cam.constructor;
  var cols=[[225,200,155],[40,35,30],[128,128,128],[200,60,40],[60,140,70],[70,90,180],[250,250,250],[10,10,10],[180,160,120],[90,80,70],[150,190,220],[20,60,30]];
  var nr=3,nc=4;
  var tp=null; V.flyTo(V.homePose()); 
  // top view straight down over the middle of the image
  cam.position.set(0.0001,2600,0.001); V.controls.target.set(0,500,0); V.controls.update();
  var url=V.snapshot(), img=new Image(); img.src=url;
  return new Promise(function(res){ img.onload=function(){
    var cv=document.createElement('canvas'); cv.width=img.width; cv.height=img.height; var cx=cv.getContext('2d'); cx.drawImage(img,0,0);
    // image extent in scene metres: from the page data
    var D=JSON.parse(document.getElementById('sitedata').textContent);
    var out=[], worst=0;
    for (var k=0;k<12;k++){
      var r=Math.floor(k/nc), c=k%nc;
      var lon=D.img.w+(c+0.5)/nc*(D.img.e-D.img.w), lat=D.img.n-(r+0.5)/nr*(D.img.n-D.img.s);
      var x=(lon-D.lon0)*D.kx, z=-((lat-D.lat0)*D.ky);
      var v=new cam.position.constructor(x,500,z).project(cam);
      var sx=Math.round((v.x+1)/2*img.width), sy=Math.round((1-v.y)/2*img.height);
      var p=cx.getImageData(sx,sy,1,1).data, d=Math.max(Math.abs(p[0]-cols[k][0]),Math.abs(p[1]-cols[k][1]),Math.abs(p[2]-cols[k][2]));
      worst=Math.max(worst,d); out.push({want:cols[k],got:[p[0],p[1],p[2]],diff:d});
    }
    res({worst:worst,patches:out});
  }; });
})()
