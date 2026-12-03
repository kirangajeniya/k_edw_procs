-- Database: AW_STG
-- Schema: steadfast
-- Procedure: audit_source_values


CREATE PROCEDURE steadfast.audit_source_values
AS 
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vs_user_message2 VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);
        	  

	
	--Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
	  
    IF OBJECT_ID('tempdb.dbo.#MeasureResults') IS NOT NULL
        DROP TABLE #MeasureResults;  
    
    CREATE TABLE #MeasureResults
        (
          measure_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          edw_value MONEY NULL ,
          src_value MONEY NULL ,
          diff_between_edw_and_src MONEY NULL
        );
  
    BEGIN TRY   
    
		--Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

		-- Look up the measure key.
		-- try to ensure we only get one record even if there is more than one marked active (an error in the table)
				INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0 AS edw_value ,
                        0 AS src_value ,
                        0 AS diff_between_edw_and_src
                FROM    EDW_Staging.dbo.audit_measure am
                        LEFT JOIN EDW_Staging.dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
                                                              AND akv.is_active = 1
                WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN
												(
												'Steadfast Premium',
												'Steadfast Brokerage',
												'Steadfast Commission',
												'steadfast Gross Loss ALAE Paid',
                                                'steadfast Gross Loss ALAE Reserves'
												);

    
	  --Set the error message to describe the next step
      SET @vs_user_message = 'Error calculating audit values.';
    
/*---------------------------------Steadfast Source Audits---------------------------------*/

DECLARE @Premium_SF MONEY = 0;
DECLARE @Commission_SF MONEY = 0;
DECLARE @Brokerage_SF MONEY = 0;

DECLARE @GrossPaidClaim_SF MONEY = 0;
DECLARE @GrossReserve_SF MONEY = 0;

IF OBJECT_ID('tempdb..#bound_policies_edw') IS NOT NULL
DROP TABLE #bound_policies_edw;

SELECT	DISTINCT 
		m.policyLocator
INTO #bound_policies_edw
FROM	AW_SRC.socotra.modifications m
		INNER JOIN AW_SRC.socotra.policyCharacteristics pc ON pc.policyLocator = m.policyLocator
WHERE	m.modificationName LIKE '%policy.issue'
		AND m.issuedTimestamp != '1900-01-01 00:00:00.000'
		AND pc.broker_account != 'ALLIEDWBROK_PRDTEST';


IF OBJECT_ID('tempdb..#endorsements') IS NOT NULL
DROP TABLE #endorsements;

;WITH renewed AS
(
    SELECT m.policyLocator,
           COUNT(DISTINCT modificationNumber) AS renewal_count,
           MAX(modificationNumber) AS renewal_modificationNumber
    FROM AW_SRC.socotra.modifications m
    WHERE 1 = 1
          AND modificationName = 'modification.policy.renew'
    GROUP BY policyLocator
)
SELECT CASE WHEN r.renewal_modificationNumber IS NULL THEN 0
            WHEN m.modificationNumber < r.renewal_modificationNumber THEN 0 
			ELSE r.renewal_count END AS renewal_count,
            r.renewal_modificationNumber,
			M.modificationLocator,
            M.modificationNumber,
			M.modificationName,
            M.effectiveTimestamp,
            M.policyLocator,
            M.newPolicyCharacteristicsLocator,
             RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement
INTO #endorsements
 FROM 
AW_SRC.socotra.modifications AS M 
INNER JOIN #bound_policies_edw AS BPE
ON BPE.policyLocator = M.policyLocator
LEFT JOIN  renewed r 
ON 
 m.policyLocator = r.policyLocator
 WHERE m.modificationName <> 'change.policy.issue';

CREATE CLUSTERED INDEX ICX_enorsements ON #endorsements (policyLocator,modificationNumber);

/*********Get premiums from Invoice Transactions*************/
IF OBJECT_ID('tempdb.dbo.#invoice_transactions') IS NOT NULL
	DROP TABLE #invoice_transactions; 

SELECT      CASE
            WHEN o.renewal_count > 00 THEN
                CONCAT(LEFT(P.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1)))
            ELSE P.policyDisplayId END AS policyCode,
        EC.state,
        SUM(CAST(IT.transactionAmount  AS MONEY)) AS transactionAmount,
		CAST (0.0  AS MONEY)AS fsl_amount,
        IT.transactionType,
		o.modificationNumber
INTO #invoice_transactions
FROM      #endorsements   AS o
INNER JOIN AW_SRC.socotra.policies AS P
ON P.policyLocator                  = o.policyLocator
INNER JOIN AW_SRC.socotra.invoiceTransactions AS IT
ON IT.policyLocator                 = o.policyLocator
AND IT.policyModificationLocator     = o.modificationLocator
INNER JOIN AW_SRC.socotra.perilCharacteristics AS PC
   ON PC.perilCharacteristicsLocator   = IT.perilCharacteristicsLocator
    AND PC.policyLocator                 = IT.policyLocator
INNER JOIN AW_SRC.socotra.exposureCharacteristics AS EC
   ON EC.policyLocator                 = PC.policyLocator
  AND EC.exposureCharacteristicLocator = PC.exposureCharacteristicsLocator
LEFT JOIN AW_SRC.socotra.policyCharacteristics AS PC2 ON pc2.policyLocator = p.policyLocator
AND pc2.policyCharacteristicsLocator = o.newPolicyCharacteristicsLocator
WHERE    1=1
AND it.transactionType != 'tax'
--AND ec.endTimestamp <= CASE WHEN o.renewal_count > 0 THEN ISNULL(pc2.endTimestamp,GETDATE()) ELSE p.effectiveContractEndTimestamp END
AND NOT (o.modificationName ='modification.policy.withdraw' AND o.renewal_count > 0 AND latest_endorsement = 1)
GROUP BY CASE
            WHEN o.renewal_count > 00 THEN
                CONCAT(LEFT(P.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1)))
            ELSE P.policyDisplayId END,
        EC.state,
        IT.transactionType,
		o.modificationNumber;

		
--fsl amount based on state
UPDATE #invoice_transactions 
SET fsl_amount = 0.01*transactionAmount
WHERE state = 'NSW'
AND transactionType = 'premium';
	   

---Renewed and Withdrawn
INSERT INTO #invoice_transactions
(
	policyCode,
	state,
	transactionAmount,
	fsl_amount,
	transactionType,
	modificationNumber
)
SELECT PBSC.policyCode,
	   PBSC.state,
	   SUM(PBSC.transactionAmount )*-1 AS transactionAmount,
	   SUM(PBSC.fsl_amount)*-1 AS fsl_amount ,
       transactionType,
pel.modificationNumber
FROM #endorsements AS  pel
INNER JOIN   AW_SRC.socotra.policies AS P 
ON P.policyLocator = pel.policyLocator
INNER JOIN #invoice_transactions AS PBSC
on PBSC.policyCode = CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(pel.renewal_count AS CHAR(1)))			 
WHERE pel.renewal_modificationNumber > 0
	AND pel.modificationName = 'modification.policy.withdraw'
	AND pel.latest_endorsement = 1
	AND pel.modificationNumber > pbsc.modificationNumber
	AND NOT EXISTS (SELECT 1 FROM #invoice_transactions p WHERE p.policyCode = pbsc.policyCode
																		AND p.state = pbsc.state
																		AND p.modificationNumber = pel.modificationNumber)		

GROUP BY PBSC.policyCode,
          PBSC.state,
         transactionType,
       pel.modificationNumber;



SELECT	@Premium_SF = SUM(CASE WHEN IT.transactionType = 'premium' THEN It.transactionAmount+IT.fsl_amount ELSE 0 END),
@Commission_SF = 0.00 ,
@Brokerage_SF = SUM(CASE WHEN IT.transactionType = 'commission' THEN It.transactionAmount ELSE 0 END)
FROM	#invoice_transactions AS IT;

-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     src_value = @Premium_SF
        WHERE   measure_name = 'Steadfast Premium';
        UPDATE  #MeasureResults
        SET     src_value = @Commission_SF
        WHERE   measure_name = 'Steadfast Commission';
        UPDATE  #MeasureResults
        SET     src_value = @Brokerage_SF
        WHERE   measure_name = 'Steadfast Brokerage';


		--Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		--and the new values inserted as part of the same task.


		/*****claims Audits*********/	
			           
		IF OBJECT_ID('tempdb..#SFreserves_tbl') IS NOT NULL
		DROP TABLE #SFreserves_tbl;

				SELECT DISTINCT c.ClaimNumber,s.PartyType,s.subclaimLocator,s.subClaimType,CAST(sp.changeTimestamp AS DATE)AS trndat,sp.reserveBalance, CASE WHEN sp.changeType = 'reserve.opened' THEN  sp.newAmount 
																																						WHEN  sp.amountChange <> 0.0 THEN  sp.amountChange
																																						END AS mvmtamt
			            INTO #SFreserves_tbl
				FROM AW_SRC.socotra.claims AS C
				INNER JOIN AW_SRC.socotra.subclaims AS S
				ON c.claimLocator = s.claimLocator
				INNER JOIN AW_src.socotra.subclaimreserves  AS Sp(NOLOCK)
				ON Sp.subclaimLocator = S.subclaimLocator
				INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
				WHERE s.txn_Type = 'Estimate'
				AND (sp.newAmount <> 0.0 OR sp.amountChange <> 0.0)
				AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
				AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.subclaimLocator = sp.subclaimLocator AND ce.fixedFlag = 0 AND ce.subclaimType = 'reserve' AND ce.changeTimestamp = sp.changeTimestamp );
						
			INSERT INTO #SFreserves_tbl
			SELECT ClaimNumber,
                   PartyType,
                   subclaimLocator,
                   subClaimType,
                   trndat,
                   reserveBalance,
                   mvmtamt FROM AW_STG.[steadfast].[SFclaimreserveDiff_tbl];	
			;WITH    
			payments
			  AS ( SELECT c.ClaimNumber,
					 SUM(-1*sp.amount) AS amt,
					 SUM(-1*-1*sp.amount ) AS r_payment
					FROM AW_SRC.socotra.claims AS C
					INNER JOIN AW_SRC.socotra.subclaims AS S
					ON c.claimLocator = s.claimLocator
					INNER JOIN AW_src.socotra.subclaimpayments AS Sp (NOLOCK)
					ON Sp.claimLocator = C.claimLocator
					AND Sp.subclaimLocator = S.subclaimLocator
					INNER JOIN AW_SRC.socotra.policies AS P ON P.policyLocator = C.PolicyLocator
					WHERE s.txn_Type = 'Estimate'
					AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
					AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.subclaimExceptions AS ce WHERE ce.payableLocator = sp.payableLocator AND ce.fixedFlag = 0)
					GROUP BY C.ClaimNumber
				 ),
			reserves
			  AS (  SELECT c.ClaimNumber,
			            SUM(-1*c.mvmtamt)  AS amt
						FROM #SFreserves_tbl c
	                    GROUP BY C.ClaimNumber
				 )
			SELECT 
					@GrossPaidClaim_SF	=SUM(ISNULL(payments.amt,0)) ,
					@GrossReserve_SF	=SUM(ISNULL(reserves.amt,0) + ISNULL(payments.r_payment,0))
			FROM   AW_SRC.socotra.claims C
					LEFT JOIN payments ON payments.ClaimNumber = C.ClaimNumber COLLATE DATABASE_DEFAULT
					LEFT JOIN reserves ON reserves.ClaimNumber = C.ClaimNumber COLLATE DATABASE_DEFAULT
			WHERE NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.badclaimLocator_edw AS BLE WHERE BLE.claimLocator = c.claimLocator)
			
		
		UPDATE  #MeasureResults
        SET     src_value = @GrossPaidClaim_SF
        WHERE   measure_name = 'Steadfast Gross Loss ALAE Paid';
        UPDATE  #MeasureResults
        SET     src_value = @GrossReserve_SF
        WHERE   measure_name = 'Steadfast Gross Loss ALAE Reserves';
	    

        BEGIN TRANSACTION; 
	  
    	
        UPDATE  ar
        SET     ar.is_current = 0
        FROM    EDW_Staging.dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   ar.is_current = 1;

        INSERT  INTO EDW_Staging.dbo.audit_result
                ( measure_key ,
                  audit_datetime ,
                  edw_value ,
                  src_value ,
                  known_variance ,
                  diff_between_edw_and_src ,
                  is_current
                )
                SELECT DISTINCT
                        measure_key ,
                        GETDATE()  AS audit_datetime ,
                        edw_value ,
                        src_value ,
                        known_variance ,
                        diff_between_edw_and_src ,
                        1 AS is_current
                FROM    #MeasureResults;
				
      /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

      /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message2,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	