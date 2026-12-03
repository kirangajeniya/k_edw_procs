
CREATE VIEW [dbo].[vw_AthensClaimTransactionData]
AS
-- Athens Transaction level file
SELECT  mce.CLM_MSTR_REF ClaimNumber ,
        ISNULL(rsc.DRG_TRANSACTIONTYPE, 'N/A') TransactionType ,
        ISNULL(rsc.COVERAGE, 'N/A') Coverage ,
        mt2.CLAIM_MVMT_TYPE_2_NAME MovementType ,
        INVOICE_NUMBER InvoiceNumber ,
        mte.K2PERIOD_OF_TIME EntryDate ,
        mtr.K2PERIOD_OF_TIME ReportingDate ,
		---
        mtt.K2PERIOD_OF_TIME TransactionDate ,
        TRANSACTION_REFERENCE TransactionReference ,
        PAYMENTMETHOD PaymentMethod ,
        mce.CLAIMANT_NAME ClaimantName ,
		rsc.CLM_TXN_HDR TransactionID,
		----
        REPLACE(mtr.MONTH_CODE, 'M', '/') ReportingPeriod ,
        CASE WHEN GGN_OUTSTANDING_TYPE_OID = '508685' THEN 'Reserve'
             ELSE 'Payment'
        END AS ReserveOrPayment ,
        mpy.PAYEE_NAME AS PayeeName ,
        moc.ORIG_CURR_CD OriginalCurrencyCode ,
        mauth.AUTH_STATUS_NAME AuthorizationStatus ,
        ISNULL(rsc.CLM_IND_RES_USD, 0) IndemnityReserveUSD ,
        ISNULL(rsc.CLM_IND_PD_USD, 0) IndemnityPaidUSD ,
        ISNULL(rsc.CLM_DEF_RES_USD, 0) DefenseReserveUSD ,
        ISNULL(rsc.CLM_DEF_PD_USD, 0) DefensePaidUSD ,
        ISNULL(rsc.CLM_ALAE_RES_USD, 0) ALAEReserveUSD ,
        ISNULL(rsc.CLM_ALAE_PD_USD, 0) ALAEPaidUSD ,
        ISNULL(rsc.IND_DED_RES, 0) IndemnityDeductibleReserveUSD ,
        ISNULL(rsc.IND_DED_PD, 0) IndemnityDeductiblePaidUSD ,
        ISNULL(rsc.DEF_DED_RES, 0) DefenseDeductibleReserveUSD ,
        ISNULL(rsc.DEF_DED_PD, 0) DefenseDeductiblePaidUSD ,

		-- recoveries
        ISNULL(rsc.CLM_SAL_RES_USD, 0) SalvageReserveUSD ,
        ISNULL(rsc.CLM_SAL_PD_USD, 0) SalvagePaidUSD ,
        ISNULL(rsc.CLM_SUB_RES_USD, 0) SubrogationReserveUSD ,
        ISNULL(rsc.CLM_SUB_PD_USD, 0) SubrogationPaidUSD ,
		--
        ISNULL(rsc.CLM_RES_USD, 0) GrossLossALAEReserveUSD ,
        ISNULL(rsc.CLM_PD_USD, 0) GrossLossALAEPaidUSD ,
        ISNULL(rsc.CLM_RES_USD, 0) + ISNULL(rsc.CLM_PD_USD, 0) GrossLossALAEIncurredUSD
FROM    EDW_PREPROD.dbo.MAP_CLM_EDW mce
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = mce.MSTR_PLCY_PARENT
        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsc ON rsc.CLM_SECT_OID = mce.BE_ID
                                                             AND rsc.RI_ATTACHMENT_SEQUENCE_OI = '508699'
       
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 mt2 ON rsc.CLAIM_MVMT_TYPE_2_OID = mt2.BE_ID
                                                              AND mt2.END_DATE = '12/31/9999'
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_RI_ATTACHMENT_SEQ attseq ON attseq.BE_ID = rsc.RI_ATTACHMENT_SEQUENCE_OI
                                                              AND attseq.END_DATE = '12/31/9999'
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mte ON mte.BE_ID = rsc.ENTRY_DATE_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mtr ON mtr.BE_ID = rsc.REPORTING_DAY__OID
		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mtt ON mtt.BE_ID = rsc.TRANSACTION_DATE_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PAYEE_EDW mpy ON mpy.BE_ID = rsc.PAYEE_OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.BE_ID = rsc.ORIG_ORIG_CURR_OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS mauth ON mauth.BE_ID = rsc.AUTH_STATUS_OID
                                                              AND mauth.END_DATE = '12/31/9999'
WHERE   1 = 1
        AND mce.CLAIMSTPAID = '28' -- 28 = Athens
        AND RI_ATTACHMENT_SEQUENCE_OI = '508699' -- GROSS Only, not ceded



