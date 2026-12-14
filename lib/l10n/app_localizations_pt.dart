// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Metrônomo';

  @override
  String get navMetronome => 'Metrônomo';

  @override
  String get navPresets => 'Presets';

  @override
  String get navSetlists => 'Setlists';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Salvar';

  @override
  String get create => 'Criar';

  @override
  String get delete => 'Excluir';

  @override
  String get activeBadge => 'Ativo';

  @override
  String get bpmUnit => 'BPM';

  @override
  String get untitledPreset => 'Preset sem título';

  @override
  String get untitledSetlist => 'Setlist sem título';

  @override
  String presetCopyName(String originalName) {
    return '$originalName (Cópia)';
  }

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Claro';

  @override
  String get themeModeDark => 'Escuro';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get languageEnglish => 'English';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get soundClickLabel => 'Click';

  @override
  String get soundClickDescription => 'Clique nítido de precisão de estúdio';

  @override
  String get soundWoodBlockLabel => 'Madeira';

  @override
  String get soundWoodBlockDescription =>
      'Bloco de madeira quente e ressonante';

  @override
  String get soundBeepLabel => 'Bipe';

  @override
  String get soundBeepDescription => 'Tom digital claro de metrônomo';

  @override
  String get soundDrumsLabel => 'Bateria';

  @override
  String get soundDrumsDescription => 'Bumbo, aro e chimbal acústicos';

  @override
  String get subdivisionQuarter => 'Semínima';

  @override
  String get subdivisionEighths => 'Colcheias';

  @override
  String get subdivisionTriplets => 'Tercinas';

  @override
  String get subdivisionSixteenths => 'Semicolcheias';

  @override
  String pulsesPerBeat(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pulsos por tempo',
      one: '1 pulso por tempo',
    );
    return '$_temp0';
  }

  @override
  String subdivisionOptionSemantics(String label, int count) {
    return 'Subdivisão $label ($count por tempo)';
  }

  @override
  String get beatAccentStrong => 'Forte';

  @override
  String get beatAccentMedium => 'Médio';

  @override
  String get beatAccentWeak => 'Fraco';

  @override
  String get beatAccentSubdivision => 'Subdivisão';

  @override
  String get metronomeHeader => 'Metrônomo';

  @override
  String get savePresetAction => 'Salvar Preset';

  @override
  String savedPresetSnackbar(String name) {
    return 'Preset \"$name\" salvo';
  }

  @override
  String beatIndicatorPlayingSemantics(int beat, int total) {
    return 'Tempo $beat de $total';
  }

  @override
  String beatIndicatorStoppedSemantics(int beatCount) {
    String _temp0 = intl.Intl.pluralLogic(
      beatCount,
      locale: localeName,
      other: '$beatCount tempos',
      one: '1 tempo',
    );
    return 'Indicador de pulso parado, $_temp0 por compasso';
  }

  @override
  String get decreaseBpmSemantics => 'Diminuir BPM em 1';

  @override
  String get increaseBpmSemantics => 'Aumentar BPM em 1';

  @override
  String bpmValueSemantics(int bpm, String tempoMarking) {
    return '$bpm batidas por minuto, $tempoMarking';
  }

  @override
  String get bpmSliderSemantics =>
      'Controle deslizante de ajuste rápido de BPM';

  @override
  String bpmWithUnit(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get tapTempoSemantics => 'Tap tempo';

  @override
  String get tapTempoLabel => 'Tap tempo';

  @override
  String get stopMetronomeSemantics => 'Parar metrônomo';

  @override
  String get startMetronomeSemantics => 'Iniciar metrônomo';

  @override
  String get timeSignatureCaption => 'Compasso';

  @override
  String timeSignatureSelectorSemantics(String label) {
    return 'Fórmula de compasso $label. Toque para alterar.';
  }

  @override
  String get subdivisionCaption => 'Subdivisão';

  @override
  String subdivisionSelectorSemantics(String label) {
    return 'Subdivisão $label. Toque para alterar.';
  }

  @override
  String get downbeatAccentOnTooltip => 'Acento no tempo 1 ligado';

  @override
  String get downbeatAccentOffTooltip => 'Acento no tempo 1 desligado';

  @override
  String get downbeatAccentOnSemantics => 'Acento no tempo 1 ativado';

  @override
  String get downbeatAccentOffSemantics => 'Acento no tempo 1 desativado';

  @override
  String get timeSignatureSheetTitle => 'Compasso';

  @override
  String get timeSignaturePresetsSection => 'Predefinições';

  @override
  String timeSignatureOptionSemantics(String label) {
    return 'Compasso $label';
  }

  @override
  String get customMeterSection => 'Compasso personalizado';

  @override
  String get beatsPerBarLabel => 'Tempos por compasso';

  @override
  String get numeratorRangeLabel => 'Numerador (1–16)';

  @override
  String get decreaseBeatsPerBarSemantics => 'Diminuir tempos por compasso';

  @override
  String get increaseBeatsPerBarSemantics => 'Aumentar tempos por compasso';

  @override
  String get noteValueDenominatorLabel => 'Figura (denominador)';

  @override
  String denominatorSemantics(int denom) {
    return 'Denominador $denom';
  }

  @override
  String get subdivisionsSheetTitle => 'Subdivisões';

  @override
  String get nextBarBadge => 'Próx. compasso';

  @override
  String get exitSetlistTooltip => 'Sair da setlist';

  @override
  String get previousSongSemantics => 'Música anterior na setlist';

  @override
  String get nextSongSemantics => 'Próxima música na setlist';

  @override
  String setlistPosition(int current, int total) {
    return '$current de $total';
  }

  @override
  String get preferencesHeader => 'Preferências';

  @override
  String get backToMetronomeTooltip => 'Voltar ao metrônomo';

  @override
  String get appearanceSectionHeader => 'Aparência';

  @override
  String get appearanceDescription =>
      'Escolha entre modo escuro, modo claro ou siga a aparência do sistema.';

  @override
  String get physicalMetronomeStyleTitle => 'Estilo de metrônomo físico';

  @override
  String get bpmSliderPositionTitle => 'Posição do controle de BPM';

  @override
  String get bpmSliderPositionSubtitle =>
      'Posicione o controle vertical de andamento à esquerda ou à direita para maior conforto.';

  @override
  String get bpmSliderPositionLeft => 'Esquerda';

  @override
  String get bpmSliderPositionRight => 'Direita';

  @override
  String get languageSectionHeader => 'Idioma';

  @override
  String get languageDescription =>
      'Escolha o idioma do aplicativo ou siga o idioma do dispositivo.';

  @override
  String get soundsSectionHeader => 'Sons e volumes';

  @override
  String get soundsDescription =>
      'Selecione o timbre do clique, equilibre os volumes dos tempos forte, fraco e subdivisões ou silencie o áudio mantendo o pulso visual.';

  @override
  String get muteAudioTitle => 'Silenciar áudio';

  @override
  String get muteAudioSubtitle =>
      'Silencia o clique mantendo o indicador visual ativo';

  @override
  String get strongBeatVolumeLabel => 'Tempo Forte';

  @override
  String get weakBeatsVolumeLabel => 'Tempos Fracos';

  @override
  String get subdivisionsVolumeLabel => 'Subdivisões';

  @override
  String volumeSliderSemantics(String label) {
    return 'Volume de $label';
  }

  @override
  String get playbackSectionHeader => 'Reprodução';

  @override
  String get keepScreenAwakeTitle => 'Manter tela ligada';

  @override
  String get keepScreenAwakeSubtitle =>
      'Evita que a tela desligue automaticamente enquanto o metrônomo estiver tocando.';

  @override
  String get backgroundPlaybackSectionHeader => 'Segundo plano';

  @override
  String get backgroundPlaybackTitle => 'Tocar em segundo plano';

  @override
  String get backgroundPlaybackSubtitle =>
      'Mantém o metrônomo tocando com notificação de mídia e controles na tela bloqueada ao sair do app.';

  @override
  String get notificationPermissionPromptTitle =>
      'Controles na notificação desativados';

  @override
  String get notificationPermissionPromptSubtitle =>
      'Permita notificações para exibir controles na barra de notificações e tela bloqueada.';

  @override
  String get notificationPermissionAllowButton => 'Permitir';

  @override
  String get notificationPermissionSettingsButton => 'Abrir configurações';

  @override
  String get presetsHeader => 'Presets';

  @override
  String get newPresetButton => 'Novo Preset';

  @override
  String get searchPresetsPlaceholder => 'Buscar';

  @override
  String get clearSearchTooltip => 'Limpar busca';

  @override
  String presetCardSemantics(String name, int bpm, String timeSignature) {
    return '$name, $bpm BPM, $timeSignature';
  }

  @override
  String unfavoritePresetTooltip(String name) {
    return 'Remover $name dos favoritos';
  }

  @override
  String favoritePresetTooltip(String name) {
    return 'Favoritar $name';
  }

  @override
  String presetBpmTempoSummary(int bpm, String tempoMarking) {
    return '$bpm BPM · $tempoMarking';
  }

  @override
  String get accentOnBadge => 'Acento ligado';

  @override
  String get accentOffBadge => 'Acento desligado';

  @override
  String editPresetTooltip(String name) {
    return 'Editar $name';
  }

  @override
  String duplicatePresetTooltip(String name) {
    return 'Duplicar $name';
  }

  @override
  String deletePresetTooltip(String name) {
    return 'Excluir $name';
  }

  @override
  String noPresetsMatchQuery(String query) {
    return 'Nenhum preset corresponde a \"$query\"';
  }

  @override
  String get noPresetsSavedTitle => 'Nenhum preset salvo ainda';

  @override
  String get noPresetsMatchSubtitle =>
      'Tente outra palavra-chave ou limpe o filtro de busca.';

  @override
  String get noPresetsSavedSubtitle =>
      'Salve andamento, compasso, subdivisão e notas de ensaio para acesso rápido em um toque.';

  @override
  String get clearSearchButton => 'Limpar Busca';

  @override
  String get createPresetButton => 'Criar Preset';

  @override
  String get deletePresetDialogTitle => 'Excluir Preset?';

  @override
  String deletePresetDialogMessage(String name) {
    return 'Tem certeza de que deseja excluir \"$name\"? Esta ação não pode ser desfeita.';
  }

  @override
  String deletePresetSetlistWarning(int count, String setlistNames) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Aviso: Usado em $count setlists: $setlistNames. Excluir este preset irá removê-lo dessas setlists.',
      one:
          'Aviso: Usado em 1 setlist: $setlistNames. Excluir este preset irá removê-lo dessa setlist.',
    );
    return '$_temp0';
  }

  @override
  String get presetNameRequiredError => 'Digite um nome para salvar o preset.';

  @override
  String get editPresetSheetTitle => 'Editar preset';

  @override
  String get newPresetSheetTitle => 'Novo preset';

  @override
  String get removeFromFavoritesTooltip => 'Remover dos favoritos';

  @override
  String get markAsFavoriteTooltip => 'Marcar como favorito';

  @override
  String get presetNameLabel => 'Nome do preset';

  @override
  String get presetNameOptionalLabel => 'Nome do preset (opcional)';

  @override
  String presetAutoNameFormat(int bpm, String timeSignature) {
    return '$bpm BPM · $timeSignature';
  }

  @override
  String get closeSheetTooltip => 'Fechar';

  @override
  String get presetSettingsSummaryLabel => 'Configurações do metrônomo';

  @override
  String get customizeParametersButton => 'Personalizar ajustes';

  @override
  String get hideParametersButton => 'Ocultar ajustes';

  @override
  String get presetNamePlaceholder => 'ex: Levada de Abertura';

  @override
  String get presetNoteLabel => 'Nota (opcional)';

  @override
  String get presetNotePlaceholder => 'ex: Contagem no início';

  @override
  String get tempoSectionLabel => 'Andamento';

  @override
  String get decreasePresetBpmSemantics => 'Diminuir BPM do preset';

  @override
  String get increasePresetBpmSemantics => 'Aumentar BPM do preset';

  @override
  String beatsCountLabel(int count) {
    return 'Tempos: $count';
  }

  @override
  String get accentOnBeat1Label => 'Acento no tempo 1';

  @override
  String get saveChangesButton => 'Salvar Alterações';

  @override
  String get savePresetButton => 'Salvar Preset';

  @override
  String get setlistsHeader => 'Setlists';

  @override
  String get newSetlistButton => 'Nova Setlist';

  @override
  String get newSetlistDialogTitle => 'Nova Setlist';

  @override
  String get renameSetlistDialogTitle => 'Renomear Setlist';

  @override
  String get deleteSetlistDialogTitle => 'Excluir Setlist?';

  @override
  String deleteSetlistDialogMessage(String name) {
    return 'Tem certeza de que deseja excluir \"$name\"? Seus presets salvos permanecerão na biblioteca.';
  }

  @override
  String get emptySetlistPreview =>
      'Setlist vazia — toque para adicionar presets';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
      zero: '0 músicas',
    );
    return '$_temp0';
  }

  @override
  String setlistCardSemantics(String name, String songCountLabel) {
    return '$name, $songCountLabel';
  }

  @override
  String setlistCardSubtitle(String songCountLabel, String previewText) {
    return '$songCountLabel · $previewText';
  }

  @override
  String get activateSetlistButton => 'Ativar';

  @override
  String renameSetlistTooltip(String name) {
    return 'Renomear $name';
  }

  @override
  String deleteSetlistTooltip(String name) {
    return 'Excluir $name';
  }

  @override
  String get noSetlistsTitle => 'Nenhuma setlist ainda';

  @override
  String get noSetlistsSubtitle =>
      'Agrupe seus presets salvos em setlists ordenadas para shows ou ensaios com transições sincronizadas por compasso.';

  @override
  String get createSetlistButton => 'Criar Setlist';

  @override
  String get setlistNameRequiredError => 'Digite um nome para a setlist.';

  @override
  String get setlistNameLabel => 'Nome da setlist';

  @override
  String get setlistNamePlaceholder => 'ex: Show de Sexta';

  @override
  String setlistSongCountAndReorderHint(String songCountLabel) {
    return '$songCountLabel · Arraste para reordenar';
  }

  @override
  String get renameSetlistGenericTooltip => 'Renomear setlist';

  @override
  String get addPresetButton => 'Adicionar Preset';

  @override
  String get emptySetlistDetailTitle => 'Esta setlist ainda não tem músicas.';

  @override
  String get emptySetlistDetailSubtitle =>
      'Toque em \"Adicionar Preset\" acima para montar a ordem das músicas.';

  @override
  String removePresetTooltip(String name) {
    return 'Remover $name';
  }

  @override
  String get addPresetPickerTitle => 'Adicionar preset à setlist';

  @override
  String get addPresetPickerEmpty =>
      'Nenhum preset salvo ainda. Crie um preset na aba Presets primeiro.';

  @override
  String get undoAction => 'Desfazer';

  @override
  String get goToMetronomeAction => 'Metrônomo';

  @override
  String moreActionsTooltip(String name) {
    return 'Mais ações para $name';
  }

  @override
  String get editAction => 'Editar';

  @override
  String get renameAction => 'Renomear';

  @override
  String get duplicateAction => 'Duplicar';

  @override
  String get removeAction => 'Remover';

  @override
  String get favoriteAction => 'Favoritar';

  @override
  String get unfavoriteAction => 'Desfavoritar';

  @override
  String get addToSetlistAction => 'Adicionar à setlist';

  @override
  String get openSetlistAction => 'Ver músicas';

  @override
  String get playFromHereAction => 'Tocar a partir desta';

  @override
  String get removeFromSetlistAction => 'Remover da setlist';

  @override
  String filterAllLabel(int count) {
    return 'Todos ($count)';
  }

  @override
  String filterFavoritesLabel(int count) {
    return 'Favoritos ($count)';
  }

  @override
  String get noFavoritePresetsTitle => 'Nenhum preset favorito ainda';

  @override
  String get noFavoritePresetsSubtitle =>
      'Toque na estrela ou deslize para a direita em qualquer preset para fixar seus favoritos aqui.';

  @override
  String get showAllPresetsButton => 'Ver Todos os Presets';

  @override
  String presetLoadedSnackbar(String name) {
    return 'Preset \"$name\" carregado';
  }

  @override
  String presetDuplicatedSnackbar(String name) {
    return 'Preset \"$name\" duplicado';
  }

  @override
  String presetDeletedSnackbar(String name) {
    return 'Preset \"$name\" excluído';
  }

  @override
  String presetDeletedWithSetlistsSnackbar(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Preset \"$name\" excluído (removido de $count setlists)',
      one: 'Preset \"$name\" excluído (removido de 1 setlist)',
    );
    return '$_temp0';
  }

  @override
  String presetAddedToSetlistSnackbar(String presetName, String setlistName) {
    return '\"$presetName\" adicionado à \"$setlistName\"';
  }

  @override
  String selectSetlistForPresetTitle(String name) {
    return 'Adicionar \"$name\" à setlist';
  }

  @override
  String get createNewSetlistOption => 'Criar nova setlist';

  @override
  String setlistCopyName(String originalName) {
    return '$originalName (Cópia)';
  }

  @override
  String setlistActivatedSnackbar(String name) {
    return 'Setlist \"$name\" ativada';
  }

  @override
  String setlistDuplicatedSnackbar(String name) {
    return 'Setlist \"$name\" duplicada';
  }

  @override
  String setlistDeletedSnackbar(String name) {
    return 'Setlist \"$name\" excluída';
  }

  @override
  String songRemovedFromSetlistSnackbar(String name) {
    return '\"$name\" removida da setlist';
  }

  @override
  String songsAddedToSetlistSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas à setlist',
      one: '1 música adicionada à setlist',
    );
    return '$_temp0';
  }

  @override
  String addSelectedPresetsButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicionar $count músicas',
      one: 'Adicionar 1 música',
      zero: 'Adicionar selecionados',
    );
    return '$_temp0';
  }

  @override
  String get searchPresetsInPickerPlaceholder => 'Buscar';

  @override
  String get activateSetlistActiveButton => 'Ativa · Reiniciar';

  @override
  String get setlistEmptyActionHint => 'Adicione músicas para ativar';

  @override
  String get aboutSectionHeader => 'Sobre';

  @override
  String get aboutAppVersionTitle => 'Versão do app';

  @override
  String get aboutSourceCodeTitle => 'Código fonte';

  @override
  String get aboutSourceCodeSubtitle => 'Ver no GitHub';

  @override
  String get aboutDeveloperTitle => 'Desenvolvido por Mateus Navarro';

  @override
  String get aboutDeveloperSubtitle => 'Perfil no GitHub';

  @override
  String get aboutPrivacyPolicyTitle => 'Política de privacidade';

  @override
  String get aboutOpenLinkError => 'Não foi possível abrir o link';
}
