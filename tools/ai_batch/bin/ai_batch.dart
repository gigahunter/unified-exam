import 'dart:io';

import 'package:exam_content_tools/exam_content_tools.dart';

Future<void> main(List<String> args) async {
  final scriptDir = File.fromUri(Platform.script).parent;
  final runnerRoot = scriptDir.parent;
  final exclusionsFile =
      File('${runnerRoot.path}/config/code_exclusions.json');
  final promptConfigFile =
      File('${runnerRoot.path}/config/batch_prompt_config.json');

  await runAiBatchCli(
    args,
    defaultPromptConfig: BatchPromptConfig.load(promptConfigFile),
    defaultExclusionsFile: exclusionsFile,
  );
}
