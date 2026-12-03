-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox



/*
--exec edw_staging.dbo.audit_openbox_source_values  -- 21 second runtime

  SELECT am.measure_key, am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
  , ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
  , ar.audit_datetime
  FROM EDW_Staging.dbo.audit_measure am
  LEFT JOIN EDW_Staging.dbo.audit_result ar
  ON am.measure_key = ar.measure_key
  AND ar.is_current = 1
  WHERE am.is_active = 1
  AND GetDate() BETWEEN start_datetime AND end_datetime
  AND am.measure_name LIKE 'openbox%'
  ORDER BY am.measure_order

  --check yesterday/today diff
SELECT * FROM dbo.audit_measure am
SELECT TOp 10 * FROM dbo.audit_result am WHERE measure_key = 17 ORDER BY audit_datetime DESC  -- 10868494038.75 yesterday premium
SELECT TOp 10 * FROM dbo.audit_result am WHERE measure_key = 144 ORDER BY audit_datetime DESC  -- 103157267.36 yesterday premium

--exec edw_staging.dbo.audit_openbox  -- 100 second runtime... or 5 minutes... or 11 minutes....
*/


CREATE PROCEDURE dbo.audit_openbox
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_openbox
	**		Desc:	Writes the edw and openbox claim values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**		09/09/2022  Robert Mc Gonigle   Initial creation as part of Openbox RI EDW2 integration. PTE-168
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        	  
	--Audit values        
	DECLARE @EDW_openboxri_Premium MONEY = 0
	DECLARE @EDW_openboxri_Brokerage MONEY = 0
    DECLARE @EDW_openboxri_Commission MONEY = 0
    DECLARE @EDW_openboxri_GrossLossALAEPaid MONEY = 0
    DECLARE @EDW_openboxri_GrossLossALAEReserves MONEY = 0
    DECLARE @EDW_openboxriTodayPremium MONEY = 0
    DECLARE @EDW_openboxriYesterdayPremium MONEY = 0

	DECLARE @EDW_Openbox_Premium MONEY = 0
	DECLARE @EDW_OpenboxTodayPremium MONEY = 0
	DECLARE @EDW_OpenboxYesterdayPremium MONEY = 0

	DECLARE @EDW_Openbox_Brokerage MONEY = 0
	DECLARE @EDW_Openbox_Commission MONEY = 0

	DECLARE @vnEDWClaimReserveDirect MONEY = 0
	DECLARE @vnEDWClaimPaymentDirect MONEY = 0
	DECLARE @vnEDWClaimReserveAssumed MONEY = 0
	DECLARE @vnEDWClaimPaymentAssumed MONEY = 0

	--EDW values     
    DECLARE @CededPremium MONEY = 0;
    DECLARE @CededCommission MONEY = 0;
    DECLARE @CededLossPaid MONEY = 0;
    DECLARE @CededLossReserves MONEY = 0; 
	DECLARE @CededTax MONEY = 0;
		
    --Procede values
	DECLARE @PCD_CededPremium MONEY = 0;
	DECLARE @PCD_CededCommission MONEY= 0;
	DECLARE @PCD_CededLossPaid MONEY = 0;
	DECLARE @PCD_CededLossReserve MONEY = 0;
	DECLARE @PCD_CededTax MONEY = 0;

    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (  
      audit_key INT NOT NULL ,
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
    INSERT INTO #MeasureResults
    SELECT DISTINCT
        0 AS audit_key,
        am.measure_key AS measure_key,
        am.measure_name AS measure_name,
        ISNULL(akv.known_variance, 0) AS known_variance,
        0.00 AS edw_value,
        0.00 AS src_value,
        0.00 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
    ON am.measure_key = akv.measure_key
    AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
    AND akv.is_active = 1
    WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('OpenBox RI Premium', 'OpenBox RI Brokerage', 'OpenBox RI Commission'
	    , 'OpenBox RI Gross Loss ALAE Paid', 'OpenBox RI Gross Loss ALAE Reserves'
		, 'OpenBox RI Premium EDW yesterday / EDW today'
		, 'OpenBox Premium', 'Openbox Premium EDW yesterday / EDW today'
		, 'OpenBox Brokerage', 'Openbox Commission'
		, 'Openbox Gross Loss ALAE Paid', 'Openbox Gross Loss ALAE Reserves'
        , 'OpenBox Ceded Premium', 'OpenBox Ceded Commission', 'OpenBox Ceded Taxes'
		, 'OpenBox Ceded Loss Paid', 'OpenBox Ceded Loss Reserves');

	UPDATE mr 
	SET audit_key = ar.audit_key, src_value = ar.src_value
	FROM #MeasureResults mr
	JOIN (
	SELECT TOP 17 ar.audit_key, ar.measure_key, ar.src_value, ar.audit_datetime FROM EDW_Staging.dbo.audit_result ar
	LEFT JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
					WHERE   GETDATE() BETWEEN am.start_datetime
						AND     am.end_datetime
			AND am.is_active = 1
    AND am.measure_name IN ('OpenBox RI Premium', 'OpenBox RI Brokerage', 'OpenBox RI Commission'
	    , 'OpenBox RI Gross Loss ALAE Paid', 'OpenBox RI Gross Loss ALAE Reserves'
		, 'OpenBox RI Premium EDW yesterday / EDW today'
		, 'OpenBox Premium', 'Openbox Premium EDW yesterday / EDW today'
		, 'OpenBox Brokerage', 'Openbox Commission'
		, 'Openbox Gross Loss ALAE Paid', 'Openbox Gross Loss ALAE Reserves'
        , 'OpenBox Ceded Premium', 'OpenBox Ceded Commission', 'OpenBox Ceded Taxes'
		, 'OpenBox Ceded Loss Paid', 'OpenBox Ceded Loss Reserves')
   AND ar.is_current = 1 ORDER BY ar.audit_datetime DESC) ar
             ON mr.measure_key = ar.measure_key

	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

    --  EDW openboxri - PREMIUM
SELECT --acs.CNTRCT_SEC_NBR,
  @EDW_openboxri_Premium = SUM(rsric.AWAC_EST_PREM_USD)
, @EDW_openboxri_Brokerage = SUM(AWAC_BRKRG_FEE_USD)
FROM EDW_PREPROD.WHSUSR.RS_RI_UNDERWRITING rsric
JOIN EDW_PREPROD.dbo.att_cntrct_sec acs
ON rsric.CNTRCT_SEC_OID = acs.BE_ID
WHERE acs.CNTRCT_SEC_NBR LIKE 'P%'
AND acs.END_DATE = '9999-12-31 00:00:00.000'
--GROUP BY acs.CNTRCT_SEC_NBR
--ORDER BY acs.CNTRCT_SEC_NBR

    --EDW RS_RI_CLAIMS
SELECT --CLM_CD, 
  @EDW_openboxri_GrossLossALAEPaid = SUM(IDMNT_A_1)
, @EDW_openboxri_GrossLossALAEReserves = SUM(CHNG_R_1)
FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
WHERE CLM_CD LIKE 'L%'


--Openbox premium AR1323
    ;WITH    policy_list
          AS (SELECT    DISTINCT
                        mpd.PLCY_NBR COLLATE DATABASE_DEFAULT AS PLCY_NBR
               FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                        JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
               WHERE    mpd.BE_ID LIKE 'L%'
                        AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.
             )
    SELECT  @EDW_Openbox_Premium = SUM(ISNULL(EDW_PREMIUM, 0)) 
    FROM    policy_list plist
            LEFT JOIN ( 
--edw_preprod direct premium
                        SELECT  PLCY_NBR ,
                                EDW_PREMIUM ,
                                EDW_COMMISION ,
                                status_name
                        FROM    ( SELECT    mpd.PLCY_NBR ,
											CASE
												WHEN pst.BE_NAME IN ('NTU') 
													THEN 0
													ELSE SUM(rs.PREMIUM) 
												END AS EDW_PREMIUM ,
                                            SUM(rs.COMMISION) AS EDW_COMMISION ,
                                            pst.BE_NAME AS status_name
                                  FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                                            JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                                            LEFT JOIN EDW_PREPROD..ATT_PLCY_STAT pst ON pst.PLCY_STAT_CD = mpd.PLCY_STAT_CD
                                  WHERE     mpd.BE_ID LIKE 'L%'
                                            AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.											
                                  GROUP BY  mpd.PLCY_NBR ,
                                            pst.BE_NAME
                                ) l
                        WHERE   EDW_PREMIUM != 0
                      ) AS b ON b.PLCY_NBR = plist.PLCY_NBR COLLATE DATABASE_DEFAULT
	
--OB Brokerage and Commission
	SELECT  'edw' as source_system
		   , mpd.PLCY_NBR AS policy_number,
			CASE WHEN pst.BE_NAME IN ( 'NTU' ) THEN 0
				 ELSE SUM(rs.PREMIUMUSD)
			END AS premium_usd ,
			SUM(rs.COMMISSIONUSD) AS commission_usd ,
			SUM(rs.BROKERAGEUSD) AS brokerage_usd ,
			SUM(rs.DIRECT_TAX_USD) AS tax_usd
	into    #EDWOBBRK
	FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
			LEFT JOIN EDW_PREPROD..ATT_PLCY_STAT pst ON pst.PLCY_STAT_CD = mpd.PLCY_STAT_CD
	WHERE   rs.source_key = 1 and rs.CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.   
			AND mpd.PLCY_NBR NOT IN ('P34632X22A')  -- in the source audit query, this policy is excluded because it has a status of 'NTU'
			                                        -- so we need to exclude it here too.
	GROUP BY mpd.PLCY_NBR ,
			pst.BE_NAME

select @EDW_Openbox_Brokerage = Sum(brokerage_usd),
@EDW_Openbox_Commission = sum(commission_usd)
From #EDWOBBRK

-- Gross loss and alae paid
--EDW
  -- summary for reserve + payment by direct or assumed
    select
     @vnEDWClaimReserveDirect = isnull(SUM(CLM_RES_ORIG),0)-- represent field from ClaimMovement.dTotalReserveMovementSettShare
    ,@vnEDWClaimPaymentDirect = isnull(SUM(CLM_PD_ORIG),0) -- represent field from ClaimMovement.dPaidThisTimeSettShare
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM c
    WHERE CLM_SECT_OID LIKE 'L%'

    SELECT  @vnEDWClaimReserveAssumed = ISNULL(SUM(CHNG_R_1
                                                   + CHNG_AC_R_1
                                                   + CHNG_RES_F_1), 0)-- represent field FROM ClaimMovement.dTotalReserveMovementSettShare
            ,
            @vnEDWClaimPaymentAssumed = ISNULL(SUM(IDMNT_A_1
                                                 + EXPNS_A_1), 0)-- represent field FROM ClaimMovement.dPaidThisTimeSettShare
    FROM    EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
    WHERE   CLM_CD LIKE 'L%'

--CEDED

	  --EDW
	  -- Direct Underwriting Amounts
    	SELECT
		@CededPremium=isNull(SUM(CEDEDPREMIUMUSD),0),
		@CededCommission=isNull(SUM(CEDING_COMMISSION_USD),0),
		@CededTax=SUM(CEDED_TAX_USD)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
		WHERE MP.POLICY_SOURCE = 'OPENBOX'
		AND CEDED_MSTR_PLCY_OID like 'RI%'
		
		-- End Underwriting section
		
		--Claims
    	SELECT
		@CededLossPaid=isNull(SUM(clm.CLM_PD_RI_USD),0),
		@CededLossReserves=isNull(SUM(clm.CLM_RES_RI_USD),0)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm	WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map WITH(NOLOCK) ON clm.CLM_SECT_OID = map.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
		where POL.POLICY_SOURCE = 'OPENBOX'
			AND [CLM_TXN_HDR]  LIKE  'PROCEDE%' 
		
		 --end claims
		
		--Procede OpenBox
		--Premium
		;
		WITH CTE AS 
			(
			SELECT  cast(round(CASE CurrencyCode 
			WHEN 'USD' THEN TransactionAmount
			ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
			where CededTransactionCode in ('WP','EPR') and InRiskOriginCode = 'OBOX'			
			)
		SELECT @PCD_CededPremium = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)*-1 
		FROM CTE
		;
		--Commissions
		WITH CTE as (
			SELECT  cast(round(
			CASE CurrencyCode 
			WHEN 'USD' THEN TransactionAmount
			ELSE TransactionAmount/ForeignExchangeRate END, 2)   as MONEY) as TransactionAmountUSD
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX  WITH(NOLOCK)
			where CededTransactionCode IN ('COM', 'COMTAX', 'COMIPT') and InRiskOriginCode = 'OBOX'
			)
		SELECT @PCD_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
		FROM CTE
					;
					
			--Procede Paid Losses 
			WITH CTE as (
				SELECT  cast(round(
				CASE CurrencyCode 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) as TransactionAmountUSD
				FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX  WITH(NOLOCK)
				Where PaidReserveFlag='P' and InRiskOriginCode = 'OBOX'
						)
			SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
			FROM CTE
							;
			--Procede  Reserves
			WITH CTE as (
				SELECT  cast(round(
				CASE CurrencyCode 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/ForeignExchangeRate 	END
					* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
								, 2)   as MONEY) as TransactionAmountUSD
				FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK)
				Where PaidReserveFlag='R' and InRiskOriginCode = 'OBOX')
			SELECT  @PCD_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
			FROM CTE
			;
				
		--Procede Taxes
					WITH CTE as 
							(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode IN ('TAX', 'IPT') and InRiskOriginCode = 'OBOX')
					SELECT @PCD_CededTax = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
					FROM CTE
		

	  --'Openbox Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
	--'openboxri Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
      DECLARE @YesterdayMidnight DATETIME ,
          @MostRecentAuditKey INT;
          
      SELECT  @YesterdayMidnight = DATEADD(ss, -1, ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ))-.125;
    
  --Now get the audit result we want closest (earlier) to that time
      SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
      FROM    dbo.audit_result ar
              JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
      WHERE   mr.measure_name = 'OpenBox RI Premium'
              AND ar.audit_datetime <= @YesterdayMidnight
	          AND ar.edw_value != 0
       
      SELECT  @EDW_openboxriYesterdayPremium = edw_value
      FROM    dbo.audit_result
      WHERE   audit_key = @MostRecentAuditKey;


	  --'Openbox Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
  	--SET @EDW_OpenboxTodayPremium = @EDW_Openbox_Premium

    
    --Now get the audit result we want closest (earlier) to that time
    SELECT @MostRecentAuditKey = MAX(ar.audit_key)
    FROM dbo.audit_result ar
    JOIN #MeasureResults mr
    ON ar.measure_key = mr.measure_key
    WHERE mr.measure_name = 'Openbox Premium'
    AND ar.audit_datetime <= @YesterdayMidnight
	AND ar.edw_value != 0
       
  	SELECT @EDW_OpenboxYesterdayPremium = edw_value
    FROM dbo.audit_result
    WHERE audit_key = @MostRecentAuditKey


  	SET @EDW_OpenboxTodayPremium = @EDW_Openbox_Premium

	--'openboxri Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
    SET @EDW_openboxriTodayPremium = @EDW_openboxri_Premium;

    UPDATE #MeasureResults
    SET     edw_value = @EDW_openboxriTodayPremium
           ,src_value = @EDW_openboxriYesterdayPremium
    WHERE   measure_name = 'OpenBox RI Premium EDW yesterday / EDW today'; 

    UPDATE #MeasureResults
    SET edw_value = @EDW_OpenboxTodayPremium
	   ,src_value = @EDW_OpenboxYesterdayPremium
    WHERE measure_name = 'Openbox Premium EDW yesterday / EDW today'
          
	-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
	UPDATE #MeasureResults
    SET edw_value = @EDW_openboxri_Premium
    WHERE measure_name = 'OpenBox RI Premium'
  
	UPDATE #MeasureResults
    SET edw_value = @EDW_openboxri_Brokerage
    WHERE measure_name = 'OpenBox RI Brokerage'
  
	UPDATE #MeasureResults
    SET edw_value = @EDW_openboxri_GrossLossALAEPaid
    WHERE measure_name = 'OpenBox RI Gross Loss ALAE Paid'

	UPDATE #MeasureResults
    SET edw_value = @EDW_openboxri_GrossLossALAEReserves
    WHERE measure_name = 'OpenBox RI Gross Loss ALAE Reserves'

    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Premium
    WHERE measure_name = 'OpenBox Premium'

    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Brokerage
    WHERE measure_name = 'OpenBox Brokerage'
    
    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Commission
    WHERE measure_name = 'Openbox Commission'

    UPDATE #MeasureResults
    SET edw_value = (@vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed)
	WHERE measure_name = 'Openbox Gross Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = (@vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed)
    WHERE measure_name = 'Openbox Gross Loss ALAE Reserves'

    UPDATE  #MeasureResults
    SET     edw_value = @CededPremium
	,		src_value = @PCD_CededPremium
    WHERE   measure_name = 'OpenBox Ceded Premium';

    UPDATE  #MeasureResults
    SET     edw_value = @CededCommission
	,		src_value = @PCD_CededCommission
    WHERE   measure_name = 'OpenBox Ceded Commission';

    UPDATE  #MeasureResults
    SET     edw_value = @CededLossPaid
	,		src_value = @PCD_CededLossPaid
    WHERE   measure_name = 'OpenBox Ceded Loss Paid';

    UPDATE  #MeasureResults
    SET     edw_value = @CededLossReserves
	,		src_value = @PCD_CededLossReserve
    WHERE   measure_name = 'OpenBox Ceded Loss Reserves';

	UPDATE  #MeasureResults
    SET     edw_value = @CededTax
	,		src_value = @PCD_CededTax
    WHERE   measure_name = 'OpenBox Ceded Taxes';

    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)
    
    --SELECT  * FROM #MeasureResults

    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
      --mark any old results for these measures as expired
	  --procede behaves differently as its src and edw values are calculated in this proc - similar to yesterday values
      UPDATE  ar
      SET     ar.audit_datetime  = @vdt_process_start_datetime,
        ar.edw_value = mr.edw_value
	  , ar.src_value = CASE WHEN measure_name IN ('OpenBox RI Premium EDW yesterday / EDW today', 'Openbox Premium EDW yesterday / EDW today'
	  , 'OpenBox Ceded Premium', 'OpenBox Ceded Commission', 'OpenBox Ceded Loss Paid', 'OpenBox Ceded Loss Reserves', 'OpenBox Ceded Taxes'
	  ) THEN mr.src_value ELSE ar.src_value END  -- special case for yesterday/today and ceded
      , ar.known_variance = mr.known_variance
      , ar.diff_between_edw_and_src = mr.diff_between_edw_and_src
    --SELECT ar.is_current
      FROM    dbo.audit_result ar
              JOIN #MeasureResults mr ON ar.audit_key = mr.audit_key
      WHERE   ar.is_current = 1;

      /*Gather info for etl_controller*/

      SET @vn_rows_processed = ROWCOUNT_BIG()
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id
        
    COMMIT TRANSACTION 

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
                      