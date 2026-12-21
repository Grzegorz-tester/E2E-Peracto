import { GlobalConfig } from '../../env/global';

// Lets a feature file refer to an account or address without writing a real
// person's email into the repo (2026-12-19). Two tokens, usable anywhere in a
// value passed to the steps that call resolveTestValue:
//   {user:<user type>:email}  the resolved email of that users.json user type
//                             for the current project/env (same lookup as the
//                             login step, so staging and prod can differ)
//   {env:NAME}                the environment variable NAME (set it in .env)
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
        .replace(/\{env:([A-Z0-9_]+)\}/g, (_, name: string) => {
            const resolved = process.env[name];
            if (!resolved) {
                throw new Error(`{env:${name}} is not set: add ${name} to .env (see .env.example)`);
            }
            return resolved;
        });
