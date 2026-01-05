import { BaseDataAddress } from "@think-it-labs/edc-connector-client";

export interface EcoDriveStoreAddress extends BaseDataAddress{
  type: 'EcoDriveStore';
  folder?: string;
  file?: any;
}

