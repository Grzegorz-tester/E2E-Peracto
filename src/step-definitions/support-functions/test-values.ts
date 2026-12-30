import fs from 'fs';
import path from 'path';
import { GlobalConfig } from '../../env/global';

// {msg:<key>} reads the market's form validation messages (WAT-400,
// 2026-12-22): config/<PROJECT>_config/form-validation-messages.json, next
// to pages.json, holding the form_validation.* keys from the translations
// signed off for that locale. Lets one shared feature file assert the exact
// translated message on every market.
//
// {data:<key>} reads config/<PROJECT>_config/test-data.json the same way:
// market-specific test data (a valid postcode, the country's label) so a
// shared feature can fill an address on any market.
const jsonCache = new Map<string, Record<string, string>>();
const configValue = (token: string, fileName: string, key: string): string => {
    const file = path.join(process.cwd(), path.dirname(process.env.PAGES_URL_PATH ?? ''), fileName);
    if (!jsonCache.has(file)) {
        if (!fs.existsSync(file)) {
            throw new Error(`{${token}:${key}} needs ${file}`);
        }
        jsonCache.set(file, JSON.parse(fs.readFileSync(file, 'utf8')));
    }
    const value = jsonCache.get(file)?.[key];
    if (value === undefined) {
        throw new Error(`{${token}:${key}} is not in ${file}`);
    }
    return value;
};

// Lets a feature file refer to an account or address without writing a real
// person's email into the repo (2026-12-19). Two tokens, usable anywhere in a
// value passed to the steps that call resolveTestValue:
//   {user:<user type>:email}  the resolved email of that users.json user type
//                             for the current project/env (same lookup as the
//                             login step, so staging and prod can differ)
//   {env:NAME}                the environment variable NAME (set it in .env)
//   {msg:key}                 the market's form validation message (see above)
//   {data:key}                the market's test data (see above)
// A token that can't be resolved fails the step, instead of typing the raw
// token into a form.
export const resolveTestValue = (value: string, globalConfig: GlobalConfig): string =>
    value
        .replace(/\{user:([^:}]+):email\}/g, (_, userType: string) => {
            const email = globalConfig.usersConfig[userType]?.email;
            if (!email) {
                throw new Error(`{user:${userType}:email} has no email: check users.json has a "${userType}" user type and its <PROJECT>_<TYPE>_EMAIL is set in .env`);
            }
            return email;
        })
        .replace(/\{msg:([a-z_]+)\}/g, (_, key: string) => configValue('msg', 'form-validation-messages.json', key))
        .replace(/\{data:([a-z_]+)\}/g, (_, key: string) => configValue('data', 'test-data.json', key))
        .replace(/\{env:([A-Z0-9_]+)\}/g, (_, name: string) => {
            const resolved = process.env[name];
            if (!resolved) {
                throw new Error(`{env:${name}} is not set: add ${name} to .env (see .env.example)`);
            }
            return resolved;
        });
