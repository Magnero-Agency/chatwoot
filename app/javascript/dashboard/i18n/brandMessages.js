// Magnero: the dashboard shows the installation name (INSTALLATION_NAME,
// MAGNERO.md "Edition") where a translation names Chatwoot. Links such as
// chatwoot.com and names such as X-Chatwoot-Client or {latestChatwootVersion}
// stay as they are.
const CHATWOOT = /(^|[^\w./@{-])Chatwoot(?![\w-]|\.\w)/g;
// Characters with a meaning in vue-i18n messages.
const MESSAGE_SYNTAX = /[{}@$|]/;

const replaceIn = (value, name) => {
  if (typeof value === 'string') {
    return value.replace(CHATWOOT, (_match, before) => `${before}${name}`);
  }
  if (Array.isArray(value)) return value.map(item => replaceIn(item, name));
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [key, replaceIn(item, name)])
    );
  }
  return value;
};

export const brandMessages = (messages, name) => {
  if (!name || name === 'Chatwoot' || MESSAGE_SYNTAX.test(name)) {
    return messages;
  }
  return replaceIn(messages, name);
};

export const installationName = () =>
  typeof window === 'undefined'
    ? undefined
    : window.globalConfig?.INSTALLATION_NAME;
