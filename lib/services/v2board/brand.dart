const clientName = 'PrismVPN';
const clientWebsite = 'https://link3.cc/fnyun';
const fallbackPanel = 'https://woaizhongguo.fnyun1.vip';

String get ossUrls {
  const override = String.fromEnvironment('OSS_CONFIG_URL');
  return override.isNotEmpty ? override : 'https://prismoss.pages.dev/config.txt';
}
