const fs=require('fs');const p='app/lib/features/simulate/engine.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');const old=`  void orbitView(double dx, double dy) {
    viewYawOffset = (viewYawOffset + dx * .0055).clamp(-_viewYawLimit, _viewYawLimit).toDouble();
    viewPitchOffset = (viewPitchOffset + dy * .0024).clamp(_viewPitchMin, _viewPitchMax).toDouble();
  }`;const neu=`  void orbitView(double dx, double dy) {
    final yawLimit = view == SimView.chase ? _viewYawLimit : .62;
    final pitchMin = view == SimView.chase ? _viewPitchMin : -.10;
    final pitchMax = view == SimView.chase ? _viewPitchMax : .14;
    viewYawOffset = (viewYawOffset + dx * .0055).clamp(-yawLimit, yawLimit).toDouble();
    viewPitchOffset = (viewPitchOffset + dy * .0024).clamp(pitchMin, pitchMax).toDouble();
  }`;if(!s.includes(old))throw new Error('orbit block');s=s.replace(old,neu);fs.writeFileSync(p,s);console.log('orbit clamp updated');
