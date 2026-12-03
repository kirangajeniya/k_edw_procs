-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_premium_by_state_mvmt


CREATE PROCEDURE socotra.usp_load_premium_by_state_mvmt

AS 
    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	BEGIN TRY
	

	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#premium_by_state_current'))
	DROP TABLE #premium_by_state_current; 

	CREATE TABLE #premium_by_state_current
	(
	[policyDisplayId] VARCHAR(50),
	[SectionDetailCode] VARCHAR(155),
	[grossPremiumCurrency] VARCHAR(10),
	[grossPremium] MONEY,
	[grossCommissionCurrency] VARCHAR(10),
	[grossCommission] MONEY,
	[gst_rate] NUMERIC(2, 2) NOT NULL,
	[gst_on_commission] NUMERIC(38, 6),
	[fsl_amount] MONEY,
	[fsl_currency] VARCHAR(10),
	[gst_amount] MONEY,
	[gst_currency] VARCHAR(10),
	[stamp_amount] MONEY,
	[stamp_currency] VARCHAR(10),
	[commission] MONEY,
	[effectiveTimestamp] DATETIME,
	[edw_effectiveTimestamp] DATETIME,
	[modificationNumber] TINYINT,
	[is_current] BIT
	)

	CREATE INDEX IX_policy_sectiondetail ON #premium_by_state_current ([policyDisplayId], [SectionDetailCode]);
	
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#invoice_transactions'))
	DROP TABLE #invoice_transactions; 

	SELECT      CASE
                        WHEN o.renewal_count > 00 THEN
                            CONCAT(LEFT(P.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1)))
                        ELSE P.policyDisplayId END AS policyCode,
                   EC.state,
                   SUM(IT.transactionAmount) AS transactionAmount,
                   IT.transactionCurrency AS cur,
                   IT.transactionType,
				   o.modificationNumber,
				   o.effectiveTimestamp AS effectiveTimestamp
		 INTO #invoice_transactions
         FROM      AW_STG.steadfast.policy_endorsements_latest AS o
        INNER JOIN AW_SRC.socotra.policies AS P
           ON P.policyLocator                  = o.policyLocator
        INNER JOIN AW_SRC.socotra.invoiceTransactions AS IT
           ON IT.policyLocator                 = o.policyLocator
          AND IT.policyModificationLocator     = o.modificationLocator
        INNER JOIN AW_SRC.socotra.perilCharacteristics AS PC
           ON PC.perilCharacteristicsLocator   = IT.perilCharacteristicsLocator
          --AND PC.policyModificationLocator     = IT.policyModificationLocator
          AND PC.policyLocator                 = IT.policyLocator
        INNER JOIN AW_SRC.socotra.exposureCharacteristics AS EC
           ON EC.policyLocator                 = PC.policyLocator
          AND EC.exposureCharacteristicLocator = PC.exposureCharacteristicsLocator
		LEFT JOIN AW_SRC.socotra.policyCharacteristics AS PC2 ON pc2.policyLocator = p.policyLocator
		AND pc2.policyCharacteristicsLocator = o.policyCharacteristicsLocator
		LEFT JOIN (SELECT c.policyDisplayId,c.SectionDetailCode,MAX(c.modificationNumber) AS modificationNumber
                               FROM AW_SRC.socotra.premium_by_state_mvmt c 
                               --WHERE c.is_current = 1
		            GROUP BY c.policyDisplayId,c.SectionDetailCode
					) curr
						   ON CASE WHEN o.renewal_count > 0 THEN p.policyDisplayId+'/01' ELSE p.policyDisplayId END = curr.policyDisplayId 
						   AND RTRIM(SUBSTRING(curr.SectionDetailCode, CHARINDEX('_SEC_', curr.SectionDetailCode) + 5, LEN(curr.SectionDetailCode))) = Ec.state
        WHERE    1=1
		  AND it.transactionType != 'tax'
          --AND ec.endTimestamp >= CASE WHEN o.renewal_count > 0 THEN o.renewal_effective_date ELSE p.originalContractStartTimestamp  END
		  AND ( o.modificationName = 'modification.policy.cancel'
		        OR
				o.renewal_count = 0
		         OR
				 ec.endTimestamp <= CASE WHEN o.renewal_count > 0 THEN ISNULL(pc2.endTimestamp,GETDATE()) ELSE p.effectiveContractEndTimestamp END
		       )  
		  AND o.modificationNumber > ISNULL(CAST(curr.modificationNumber AS INT),-1)
		  AND NOT (o.renewal_count > 0 AND modificationName = 'modification.policy.withdraw' AND latest_endorsement = 1)
		  AND IT.postedTimestamp > GETDATE() - 45
        GROUP BY CASE
                      WHEN o.renewal_count > 00 THEN
                          CONCAT(LEFT(P.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1)))
                      ELSE P.policyDisplayId END,
                 EC.state,
                 IT.transactionCurrency,
                 IT.transactionType,
				 o.modificationNumber,
				 o.effectiveTimestamp;

  

	BEGIN TRANSACTION



	INSERT INTO #premium_by_state_current
	(
	    policyDisplayId,
	    SectionDetailCode,
	    grossPremiumCurrency,
	    grossPremium,
	    grossCommissionCurrency,
	    grossCommission,
	    gst_rate,
	    gst_on_commission,
	    fsl_amount,
	    fsl_currency,
	    gst_amount,
	    gst_currency,
	    stamp_amount,
	    stamp_currency,
		commission,
	    effectiveTimestamp,
	    modificationNumber,
	    is_current
	)
		SELECT p.policyCode AS policyDisplayId,
           p.policyCode + '_SEC_' + p.state AS SectionDetailCode,
             ISNULL(p.cur,'AUD') AS  grossPremiumCurrency,
             SUM(p.transactionAmount)AS  grossPremium,
			 ISNULL(c.cur,'AUD') AS grossCommissionCurrency,
             SUM(ISNULL(-1*c.transactionAmount,0.0)) grossCommission,
			 0.10 AS gst_rate,
             0.10 * SUM(ISNULL(-1*c.transactionAmount,0.0)) AS gst_on_commission,
			 SUM(ISNULL(0.00*p.transactionAmount,0.0)) AS fsl_amount,
             ISNULL(p.cur,'AUD') fsl_currency,
			 SUM(ISNULL(0.10*p.transactionAmount,0.0)) AS gst_amount,
             ISNULL(p.cur,'AUD') gst_currency ,
			 SUM(ISNULL(0.00*p.transactionAmount,0.0)) AS stamp_amount,
             ISNULL(p.cur,'AUD') stamp_currency,
			 CAST(SUM( 0.015 * p.transactionAmount) AS MONEY) AS commission,
			 p.effectiveTimestamp,
			 p.modificationNumber,
			 1 AS is_current
  FROM #invoice_transactions p
  LEFT JOIN  #invoice_transactions c
  ON p.policyCode = c.policyCode
  AND p.state = c.state
  AND p.modificationNumber = c.modificationNumber
  AND c.transactionType = 'commission'
  WHERE p.transactionType = 'premium'
  GROUP BY p.policyCode,p.cur,c.cur,p.state,p.effectiveTimestamp,p.modificationNumber;

  UPDATE pbsc
  SET fsl_amount = CASE WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'NSW' THEN 0.01*grossPremium
						   ELSE 0.0
					   END,
         stamp_amount = CASE WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'ACT' THEN 0.0
		                     WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'NSW' THEN 0.05*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'NT' THEN 0.10*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'SA' THEN 0.11*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'QLD' THEN 0.09*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'TAS' THEN 0.10*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'VIC' THEN 0.10*grossPremium
							 WHEN RTRIM(SUBSTRING(SectionDetailCode, CHARINDEX('_SEC_', SectionDetailCode) + 5, LEN(SectionDetailCode))) = 'WA' THEN 0.10*grossPremium
					 END
   FROM #premium_by_state_current AS PBSC;

			 
DELETE	#premium_by_state_current WHERE SectionDetailCode IN (SELECT SectionDetailCode FROM #premium_by_state_current GROUP BY SectionDetailCode HAVING COUNT(*)>1)
AND (fsl_currency = '' OR gst_currency = '');

--update edw_effective dates for endorsements effecting on an EARLIER PERIOD
UPDATE	mv 
SET		mv.edw_effectiveTimestamp = m.createdTimestamp
FROM	#premium_by_state_current mv	
		INNER JOIN AW_SRC.socotra.policies p ON p.policyDisplayId = CASE WHEN CHARINDEX('/',mv.policyDisplayId) > 0 THEN RTRIM(LEFT(mv.policyDisplayId,CHARINDEX('/',mv.policyDisplayId)-1)) ELSE mv.policyDisplayId END
		INNER JOIN AW_SRC.socotra.modifications m ON m.policyLocator = p.policyLocator AND m.modificationNumber = mv.modificationNumber 
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(m.effectiveTimestamp, m.effectiveTimestamp) eff
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(m.createdTimestamp, m.createdTimestamp ) cr
WHERE	
		eff.accounting_period_key != cr.accounting_period_key
		AND DATEDIFF(DD,m.createdTimestamp,m.effectiveTimestamp) < 0 ;


--Remove the existing, previous version of the PSD prices information from the table
UPDATE	AW_SRC.socotra.premium_by_state_mvmt
SET is_current = -1
WHERE	is_current = 0
		AND SectionDetailCode IN 
								(
								SELECT	c.SectionDetailCode
								FROM	#premium_by_state_current c
										INNER JOIN AW_SRC.socotra.premium_by_state_mvmt p0 WITH(NOLOCK) ON p0.policyDisplayId = c.policyDisplayId AND p0.SectionDetailCode = c.SectionDetailCode AND p0.is_current = 0
										INNER JOIN AW_SRC.socotra.premium_by_state_mvmt p1 WITH(NOLOCK) ON p1.policyDisplayId = c.policyDisplayId AND p1.SectionDetailCode = c.SectionDetailCode AND p1.is_current = 1
								WHERE	p0.modificationNumber < c.modificationNumber
										AND p1.modificationNumber < c.modificationNumber
								);

--Update the existing, current version of the PSD prices information as "Previous version" i.e. is_current = 0
UPDATE	p
SET		p.is_current = -1 ,
		p.lastmodifieddate = GETDATE()
FROM	AW_SRC.socotra.premium_by_state_mvmt p
INNER JOIN  (SELECT c.policyDisplayId,c.SectionDetailCode,MIN(c.modificationNumber) AS modificationNumber
             FROM #premium_by_state_current c
		     GROUP BY c.policyDisplayId,c.SectionDetailCode
			  )curr
		  ON p.policyDisplayId = curr.policyDisplayId AND p.SectionDetailCode = curr.SectionDetailCode 
WHERE	1=1---p.is_current = 1
AND p.modificationNumber < curr.modificationNumber ;

--Insert current version of the PSD prices information as is_current=1

INSERT INTO	AW_SRC.socotra.premium_by_state_mvmt
(   policyDisplayId,
    SectionDetailCode,
    grossPremiumCurrency,
    grossPremium,
    grossCommissionCurrency,
    grossCommission, --brokerage
    gst_rate,
    gst_on_commission,
    fsl_amount,
    fsl_currency,
    gst_amount,
    gst_currency,
    stamp_amount,
    stamp_currency,
	commission, --commission = 1.5% of premium
    effectiveTimestamp,
	edw_effectiveTimestamp,
    modificationNumber,
    is_current,
	lastmodifieddate
)
SELECT c.policyDisplayId,
       c.SectionDetailCode,
       c.grossPremiumCurrency,
       c.grossPremium,
       c.grossCommissionCurrency,
       c.grossCommission,
       c.gst_rate,
       c.gst_on_commission,
       c.fsl_amount,
       c.fsl_currency,
       c.gst_amount,
       c.gst_currency,
       c.stamp_amount,
       c.stamp_currency,
	   c.commission,
       c.effectiveTimestamp,
	   ISNULL(c.edw_effectiveTimestamp,c.effectiveTimestamp) AS edw_effectiveTimestamp,
       c.modificationNumber,
       c.is_current,
	   GETDATE() AS lastmodifieddate
FROM   #premium_by_state_current c
WHERE	NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.premium_by_state_mvmt p WHERE p.policyDisplayId = c.policyDisplayId
																			   AND p.SectionDetailCode = c.SectionDetailCode
																			   AND p.modificationNumber = c.modificationNumber
																			   AND p.is_current = 1)
AND (c.grossPremium <> 0.0 OR  c.grossCommission <> 0.0);		

---------------------------------------------------------------------------------------------------------------------------------------------------------------
/************16.10.1991 Withdraw only renewal policy not original*******/


INSERT INTO AW_SRC.socotra.premium_by_state_mvmt
(
    policyDisplayId,
    SectionDetailCode,
    grossPremiumCurrency,
    grossPremium,
    grossCommissionCurrency,
    grossCommission,
    gst_rate,
    gst_on_commission,
    fsl_amount,
    fsl_currency,
    gst_amount,
    gst_currency,
    stamp_amount,
    stamp_currency,
    effectiveTimestamp,
    modificationNumber,
    is_current,
    lastmodifieddate,
    edw_effectiveTimestamp,
    commission
)
SELECT PBSC.policyDisplayId,
       PBSC.SectionDetailCode,
       PBSC.grossPremiumCurrency,
       SUM(PBSC.grossPremium)*-1 as grossPremium,
       PBSC.grossCommissionCurrency,
       SUM(PBSC.grossCommission)*-1 as grossCommission,
       PBSC.gst_rate,
       SUM(PBSC.gst_on_commission)*-1 AS gst_on_commission,
       SUM(PBSC.fsl_amount)*-1 as fsl_amount,
       PBSC.fsl_currency,
       SUM(PBSC.gst_amount)*-1 as gst_amount,
       PBSC.gst_currency,
       SUM(PBSC.stamp_amount)*-1 as stamp_amount,
       PBSC.stamp_currency,
       pel.effectiveTimestamp,
       pel.modificationNumber,
       1 AS is_current,
       GETDATE() AS lastmodifieddate,
       pel.effectiveTimestamp AS edw_effectiveTimestamp,
       SUM(PBSC.commission)*-1 AS commission
	   --select * 
	   FROM AW_STG.steadfast.policy_endorsements_latest pel
	    INNER JOIN   AW_SRC.socotra.policies AS P 
	    ON P.policyLocator = pel.policyLocator
	   INNER JOIN AW_SRC.socotra.premium_by_state_mvmt AS PBSC
	    on PBSC.policyDisplayId = CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(pel.renewal_count AS CHAR(1)))			 
	   	WHERE pel.renewal_modificationNumber > 0
			AND pel.modificationName = 'modification.policy.withdraw'
			AND pel.latest_endorsement = 1
			AND pel.modificationNumber > pbsc.modificationNumber
			AND NOT EXISTS (SELECT 1 FROM AW_SRC.socotra.premium_by_state_mvmt p WHERE p.policyDisplayId = pbsc.policyDisplayId
																			   AND p.SectionDetailCode = pbsc.SectionDetailCode
																			   AND p.modificationNumber = pel.modificationNumber
																			   AND p.is_current = 1)		

GROUP BY PBSC.policyDisplayId,
       PBSC.SectionDetailCode,
       PBSC.grossPremiumCurrency,
	   PBSC.grossCommissionCurrency,
	   PBSC.gst_rate,
	   PBSC.fsl_currency,
	   PBSC.gst_currency,
	   PBSC.stamp_currency,
       pel.effectiveTimestamp,
       pel.modificationNumber
;

UPDATE	mv 
SET		mv.edw_effectiveTimestamp = m.createdTimestamp
FROM	AW_SRC.socotra.premium_by_state_mvmt mv	
		INNER JOIN AW_SRC.socotra.policies p ON p.policyDisplayId = CASE WHEN CHARINDEX('/',mv.policyDisplayId) > 0 THEN RTRIM(LEFT(mv.policyDisplayId,CHARINDEX('/',mv.policyDisplayId)-1)) ELSE mv.policyDisplayId END
		INNER JOIN AW_SRC.socotra.modifications m ON m.policyLocator = p.policyLocator AND m.modificationNumber = mv.modificationNumber 
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(m.effectiveTimestamp, m.effectiveTimestamp) eff
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(m.createdTimestamp, m.createdTimestamp ) cr
WHERE	
		eff.accounting_period_key != cr.accounting_period_key
		AND DATEDIFF(DD,m.createdTimestamp,m.effectiveTimestamp) < 0
        AND EXISTS (SELECT 1 FROM 
			AW_STG.steadfast.policy_endorsements_latest pel
			INNER JOIN   AW_SRC.socotra.policies AS P 
			ON P.policyLocator = pel.policyLocator
			WHERE renewal_modificationNumber > 0
			AND modificationName = 'modification.policy.withdraw'
			AND latest_endorsement = 1
			AND mv.policyDisplayId = CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(pel.renewal_count AS CHAR(1)))
); 

/******END of WIthdraw fix*********/


        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                   FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
			/*Update etl_controller:*/
       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id  
                    
      COMMIT TRANSACTION ;
            
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH		
