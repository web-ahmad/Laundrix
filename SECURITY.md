# Security

## Report privately

Please use **Security → Report a vulnerability** on GitHub if available. If private reporting is unavailable, open an issue asking the maintainer for a private contact channel. Leave out technical details, screenshots and customer information until a private channel is established.

In private, include the affected revision, platform, impact, expected behavior and a minimal example using synthetic data. Do not send credentials, database exports or personal records. Test only on installations you own or are authorized to maintain.

## Deployment status

Development is on `main`. No production release or independent security audit is claimed. Before deploying, review role assignment, database function grants, storage permissions and row policies for each business and branch. Test with separate tenants and accounts. Client-side checks alone cannot enforce access.

## Existing deployments

- Older setup scripts and builds included predictable test logins. Disable unused demo accounts, change any reused or default passwords, revoke old sessions and review account activity. Updating this repository does not change existing databases or old builds.
- Check access to internal provisioning functions in existing projects. Have a database administrator review the grant changes in the fresh setup before applying targeted changes. Do not rerun the complete script on live data.
- Use only the publishable client key in Flutter. Never bundle administrative keys or database passwords. If a secret was exposed, rotate it at its source. Removing it from a later commit does not remove earlier copies.
- Back up real installations before migrations. Use fictitious data for demos and bug reports.
