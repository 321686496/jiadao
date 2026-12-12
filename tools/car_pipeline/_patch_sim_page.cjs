const fs=require('fs');const p='app/lib/features/simulate/sim_page.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');const read=f=>fs.readFileSync('tools/car_pipeline/'+f,'utf8').replace(/\r\n/g,'\n');
const ps=s.indexOf('          Positioned.fill(\n            child: RepaintBoundary(');const pe=s.indexOf('\n          SafeArea(',ps);if(ps<0||pe<0)throw new Error('paint marker');s=s.slice(0,ps)+read('_paint_widget.txt')+s.slice(pe);
const a=s.indexOf("              Text(\n                  '科目");const b=s.indexOf('                  maxLines: 1,',a);if(a<0||b<0)throw new Error('subtitle marker');s=s.slice(0,a)+read('_hud_subtitle.txt')+s.slice(b);
const oldView=`        Pressable(
          onTap: _cycleView,
          child: Container(
            key: const ValueKey('sim-view'),`;if(!s.includes(oldView))throw new Error('view marker');s=s.replace(oldView,read('_hud_reset_chip.txt')+oldView);
const oldCycle=`  void _cycleView() {
    setState(() {
      switch (_engine.view) {`;if(!s.includes(oldCycle))throw new Error('cycle marker');s=s.replace(oldCycle,read('_cycle_view.txt'));
s=s.replace('_steerValue = (_steerValue + d.delta.dx / (large ? 160 : 110)).clamp(-1.0, 1.0);','_steerValue = (_steerValue + d.delta.dx / (large ? 230 : 170)).clamp(-1.0, 1.0);');
fs.writeFileSync(p,s);console.log('patched sim_page');
