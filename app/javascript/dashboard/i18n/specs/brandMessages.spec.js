import { brandMessages } from '../brandMessages';
import messages from '..';

describe('brandMessages', () => {
  it('puts the installation name where a translation names Chatwoot', () => {
    expect(
      brandMessages(
        {
          A: 'Welcome to Chatwoot.',
          B: { C: ["Chatwoot'ta", 'Chatwoot:**', 'Chatwoot,'] },
        },
        'Magnero Chat'
      )
    ).toEqual({
      A: 'Welcome to Magnero Chat.',
      B: { C: ["Magnero Chat'ta", 'Magnero Chat:**', 'Magnero Chat,'] },
    });
  });

  it('keeps links, headers and placeholders', () => {
    const kept = {
      A: 'See https://www.chatwoot.com/docs and chatwoot.com',
      B: 'Sent as X-Chatwoot-Client-Version',
      C: 'An update {latestChatwootVersion} is out',
      D: 'Install @chatwoot/sdk',
      E: 'Read Chatwoot.Settings',
    };
    expect(brandMessages(kept, 'Magnero Chat')).toEqual(kept);
  });

  it('changes nothing without a name, with the default name or with message syntax', () => {
    const value = { A: 'Use Chatwoot' };
    expect(brandMessages(value, undefined)).toBe(value);
    expect(brandMessages(value, 'Chatwoot')).toBe(value);
    expect(brandMessages(value, 'Brand {x}')).toBe(value);
    expect(brandMessages(value, 'Brand@home')).toBe(value);
  });

  it('builds the dashboard messages', () => {
    expect(messages.en).toBeTruthy();
    expect(messages.tr).toBeTruthy();
  });
});
