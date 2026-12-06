const path = require('node:path');
const {packageGodot} = require('C:/work/project-resume/tools/package-godot.cjs');
packageGodot({root: path.resolve(__dirname, '..'), projectId: 'LivingMansion'})
  .catch(error => {console.error(error); process.exitCode = 1;});
