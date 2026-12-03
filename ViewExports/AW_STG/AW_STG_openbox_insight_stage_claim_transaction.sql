
CREATE VIEW openbox_insight.stage_claim_transaction
AS
    /**********************************************************************************
**		Name:	lloyds.stage_claim_transaction
**		Desc:	Used as the source for the lloyds/openbox claim transactions
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		04/13/2012		Jeff Devine		Initial Version
**      06/30/2012      Jeff Devine     Refactored to match dbo.claim's staging pattern
**
**		
**********************************************************************************/

WITH    lloyds_keyed_transactions
          AS ( SELECT   ct.lClaimMovementKey AS external_key ,
                        cl.claim_key ,
                        cl.claim_mapping_key ,
                        d.accounting_period_key AS accounting_period_key ,
                        d.accounting_period_key AS adjusted_accounting_period_key ,
                        CAST(ct.dtMovementDate AS DATE) AS movement_date ,
                        ct.nSequence AS sequence_key ,
                        cpt.external_key AS payment_transaction_key ,
                        ct.lTransactionTypeKey AS transaction_type_key ,
                        tr.sTransaction AS payment_type ,
                        ct.dSettROE AS settlement_exchange_rate ,
                        scr.currency_mapping_key AS settlement_currency_mapping_key ,
                        ct.dPaidROEOrig AS original_exchange_rate ,
                        pcr.currency_mapping_key AS original_currency_mapping_key ,
                        ct.dReserveROEOrig AS reserve_exchange_rate ,
                        rco.currency_mapping_key AS reserve_currency_mapping_key ,
                        ct.dTotalReserveMovementSettShare AS reserve_in_settlement_currency ,--settlement_total_outstanding_amount,
                        ct.dPaymentSettShare AS paid_in_settlement_currency , -- settlement_total_paid_amount,
	    --ct.position_USD AS settlement_total_amount,
	    --ct.movement_USD AS settlement_movement_amount,
                        ct.dTotalReserveMovementOrigShare AS reserve_in_original_currency , -- original_total_outstanding_amount,
                        ct.dPaymentOrigShare AS paid_in_original_currency , --original_total_paid_amount,
        --ct.position_original AS original_total_incurred_amount,
        --ct.position_original AS original_total_amount,
        --ct.movement_original AS original_movement_amount,
        --ct.movement_USD AS total_outstanding_USD_amount,
                        ct.lTypeOfReserveQualifierKey , -- add once mapping tables are in place
                        ce.claim_event_mapping_key,
						sMovementReference AS transaction_reference,
                        ct.source_key
               FROM     aw_stg.openbox_insight.raw_claim_transaction ct
                        LEFT JOIN INSIGHT.mapping.claims cl ON cl.external_key = ct.lClaimKey
                                                              AND ct.source_key = cl.source_key
                                                              AND end_day_key IS NULL
                        LEFT JOIN insight.mapping.policies p ON cl.policy_key = p.policy_key
                                                              AND p.end_day_key IS NULL
                        LEFT JOIN INSIGHT.mapping.claim_payment_types cpt ON ct.lPaymentTypeKey = cpt.external_key
                                                              AND cpt.source_key = ct.source_key
                        LEFT JOIN INSIGHT.mapping.currencies scr ON ct.lSettCcyKey = scr.external_key
                                                              AND ct.source_key = scr.source_key
                        LEFT JOIN INSIGHT.mapping.currencies pcr ON ct.lPaidCcyOrigKey = pcr.external_key
                                                              AND ct.source_key = pcr.source_key
                        LEFT JOIN INSIGHT.mapping.currencies rco ON ct.lReserveCcyOrigKey = rco.external_key
                                                              AND ct.source_key = rco.source_key
						LEFT JOIN insight.mapping.claim_events ce ON ct.leventkey = ce.external_key 
															AND ct.source_key = ce.source_key
						CROSS APPLY dbo.get_transaction_date(GETDATE(),
                                                             p.inception_date)
                        AS d
                        LEFT JOIN AW_SRC.openbox_insight.TRANSACTIONTYPE tr ON tr.lTransactionTypeKey = ct.lTransactionTypeKey
               WHERE    cl.modify_datetime IS NULL -- Join to the latest version of this record
		--AND cl.external_key = 1073
             )
    SELECT  ISNULL(claim_transaction_key,
                   ROW_NUMBER() OVER ( ORDER BY row_key )) AS claim_transaction_key ,
            claim_key ,
            claim_mapping_key ,
            source_key ,
            external_key ,
            accounting_period_key ,
            adjusted_accounting_period_key ,
            movement_date ,
            payment_transaction_key ,
            payment_type ,
            transaction_type_key ,
            settlement_exchange_rate ,
            settlement_currency_mapping_key ,
            original_exchange_rate ,
            original_currency_mapping_key ,
            reserve_exchange_rate ,
            reserve_currency_mapping_key ,
            reserve_in_settlement_currency ,
            paid_in_settlement_currency ,
            reserve_in_original_currency ,
            paid_in_original_currency ,
            paid_in_original_currency / original_exchange_rate AS paid_in_USD ,
			claim_event_mapping_key,
			transaction_reference,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( ISNULL(CAST(movement_date AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(claim_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(claim_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(payment_transaction_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(transaction_type_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(settlement_currency_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(original_currency_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(reserve_currency_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(reserve_in_settlement_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_settlement_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reserve_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_original_currency AS VARCHAR(15)),
                                                              '') ))), 3, 32) AS hash_value
    FROM    ( SELECT    ct.claim_transaction_key ,
                        cs.external_key ,
                        cs.external_key AS row_key ,
                        cs.source_key ,
                        cs.claim_key ,
                        cs.claim_mapping_key ,
                        cs.accounting_period_key ,
                        cs.adjusted_accounting_period_key ,
                        cs.movement_date ,
                        cs.payment_transaction_key ,
                        cs.payment_type ,
                        cs.transaction_type_key ,
                        cs.settlement_exchange_rate ,
                        cs.settlement_currency_mapping_key ,
                        cs.original_exchange_rate ,
                        cs.original_currency_mapping_key ,
                        cs.reserve_exchange_rate ,
                        cs.reserve_currency_mapping_key ,
                        cs.reserve_in_settlement_currency ,--settlement_total_outstanding_amount,
                        cs.paid_in_settlement_currency , -- settlement_total_paid_amount,
                        cs.reserve_in_original_currency , -- original_total_outstanding_amount,
                        cs.paid_in_original_currency ,--original_total_paid_amount,
						cs.claim_event_mapping_key,
						cs.transaction_reference
              FROM      lloyds_keyed_transactions cs
                        LEFT JOIN INSIGHT.mapping.claim_transactions ct ON ct.external_key = cs.external_key
                                                              AND ct.source_key = cs.source_key
                                                              AND ct.modify_datetime IS NULL
															  AND ct.end_day_key IS NULL 
            ) source_data


