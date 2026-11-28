import axios from 'axios';
import { rootLogger } from '../util/logger';
import { allChainIds, type Chain } from './chain';
import { BEEFY_API_URL } from './config';

const logger = rootLogger.child({ module: 'chain-status' });

type ApiBeefyChain = {
    id?: string;
    status?: string;
};

type ApiBeefyChainsResponse = Record<string, ApiBeefyChain>;

export type BeefyChainApiStatuses = Partial<Record<string, string | undefined>>;

async function fetchBeefyChainStatuses(): Promise<BeefyChainApiStatuses> {
    const response = await axios.get<ApiBeefyChainsResponse>(`${BEEFY_API_URL}/chains?_cache_buster=${Date.now()}`);
    const statuses: BeefyChainApiStatuses = {};
    for (const [chainId, chain] of Object.entries(response.data ?? {})) {
        statuses[chainId] = chain?.status;
    }
    return statuses;
}

/**
 * A chain is eol unless Beefy API `/chains` reports `status: "active"` for it.
 * Chains missing from the API are considered eol.
 */
export function isChainEol(chain: Chain, apiStatuses: BeefyChainApiStatuses): boolean {
    return apiStatuses[chain] !== 'active';
}

/**
 * Fetch chain statuses from the Beefy API. Throws if the API is unreachable: there is no local fallback,
 * so we fail closed rather than risk acting on a chain that is actually eol.
 */
export async function getBeefyChainApiStatuses(): Promise<BeefyChainApiStatuses> {
    let statuses: BeefyChainApiStatuses;
    try {
        statuses = await fetchBeefyChainStatuses();
    } catch (error) {
        logger.error({ msg: 'Failed to fetch chain statuses from api', data: { error } });
        throw error;
    }
    logger.info({
        msg: 'Got chain statuses from api',
        data: {
            active: allChainIds.filter((chain) => !isChainEol(chain, statuses)),
            eol: allChainIds.filter((chain) => isChainEol(chain, statuses)),
        },
    });
    return statuses;
}
