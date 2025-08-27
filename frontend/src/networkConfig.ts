import { getFullnodeUrl } from "@mysten/sui/client";
import { createNetworkConfig } from "@mysten/dapp-kit";

const { networkConfig, useNetworkVariable, useNetworkVariables } =
  createNetworkConfig({
    devnet: {
      url: getFullnodeUrl("devnet"),
      variables: {
        packageId: "0x0",
         healthRegistry: "0x0",
      },
    },
    testnet: {
      url: getFullnodeUrl("testnet"),
      variables: {
        // Update dengan contract address yang sudah di-deploy
        packageId: "0x311fa38e8ad7ecb0a5a4eab6dfb1fdcc142cc1657c679c0cb807fa16a5ee17da",
        healthRegistry: "0xb7e01d4d98730d557d8e8a24da9c2cfdafb5d811ec76257fc904b27a2a15e970",
      },
    },
    mainnet: {
      url: getFullnodeUrl("mainnet"),
      variables: {
        packageId: "0x0",
         healthRegistry: "0x0",
      },
    },
  });

export { useNetworkVariable, useNetworkVariables, networkConfig };