/// <reference path="./repo-resources.d.ts" />

export function describeRepoResources(): RepoResourcesDescription {
	return {
		requires: {
			redis: {
				binding: { host: 'redis.local', port: 6379 },
				env: { REDIS_URL: 'redis://redis.local:6379' },
			},
			'pg-public': {
				binding: { host: 'pg-public.local', port: 5432 },
				env: { DATABASE_URL_PUBLIC: 'postgres://app:app@pg-public.local:5432/app' },
			},
		},
		provides: {
			redis: {
				type: 'compose',
				service: 'redis',
			},
			'pg-public': {
				type: 'compose',
				service: 'pg',
			},
		},
	};
}

export async function finalizeRepoResourceSetup(
	input: FinalizeRepoResourceSetupInput,
): Promise<RepoResourcesFinal> {
	const resources: Record<string, FinalizedResource> = {};

	for (const [name, resolved] of Object.entries(input.selectedResources)) {
		if (name === 'redis') {
			resources[name] = {
				...resolved,
				env: {
					REDIS_URL: `redis://${resolved.binding.host}:${String(resolved.binding.port)}`,
				},
			};
			continue;
		}
		if (name === 'pg-public') {
			resources[name] = {
				...resolved,
				env: {
					DATABASE_URL_PUBLIC: `postgres://app:app@${resolved.binding.host}:${String(resolved.binding.port)}/app`,
				},
			};
			continue;
		}
	}

	return {
		resources,
		generated: [{ kind: 'directory', path: 'unstructured', description: 'smoke-test fixtures' }],
	};
}
