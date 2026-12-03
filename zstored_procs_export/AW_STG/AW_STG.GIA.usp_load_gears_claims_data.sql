-- Database: AW_STG
-- Schema: GIA
-- Procedure: usp_load_gears_claims_data


CREATE PROCEDURE gia.usp_load_gears_claims_data
AS
SET NOCOUNT ON;
/*************************************************************************************************
**
** 2025/03 Punna Reddy - Initial version
** 2025/06 Punna Reddy - Revamped NCD CDPAPAC-1826
*************************************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

        BEGIN TRANSACTION; 

		TRUNCATE TABLE AW_STG.gia.[Gears_claims_Data_Stage];


		/*------------------------------------------------------------------------------------------PREMIUM CLAIMS--------------------------------------------------*/
			;WITH premiumclaims AS
				(
				SELECT  CLM100.claim,
						CASE WHEN  clm120.loss = 'OD' OR clm120.loss = 'KK' OR clm120.loss = 'TF' OR clm120.loss = 'LO' OR clm120.loss = 'CT'OR clm120.loss = 'FR'OR clm120.loss = 'PA' THEN 'OD'
							WHEN clm120.loss = 'WS' THEN 'W/S'
							WHEN clm120.loss = 'TB' THEN 'BI'
							WHEN clm120.loss = 'TP' OR clm120.loss = 'BO' THEN 'TP'
						ELSE 'TPFT'
						END AS claimTypeCode,
						clm100.losdat,
						CASE WHEN  clm102.clstat ='O' OR clm102.clstat = 'R' THEN 'O/S'ELSE 'CLD' END AS claimStatusCode,
						SUM( ISNULL(clm131.res,0.0) ) AS incurredAmount,
						IIF(clm120.loss ='WS','('+clm110.clmveh+') ','')+TRIM(TRIM(clm100.loss1) + ' ' + TRIM(clm100.loss2) + ' ' + TRIM(clm100.loss3)) AS claimDescription,	
					   clm100.policy AS policy
					   ,REPLACE(ISNULL(uwm301.vehreg,clm110.clmveh), ' ', '') AS vehreg
					FROM AW_SRC.premium_singapore.CLM100 AS CLM100
					LEFT JOIN AW_SRC.premium_singapore.claim_status AS CLM102 
					     ON CLM102.claim = clm100.claim
					LEFT JOIN AW_SRC.premium_singapore.CLM120 AS clm120
						 ON clm120.claim = clm100.claim
					LEFT JOIN AW_SRC.premium_singapore.clm110 AS clm110 
					     ON clm110.claim = clm120.claim AND
						 clm110.clmant = clm120.clmant 
					LEFT JOIN AW_SRC.premium_singapore.CLM131 AS clm131 
						  ON clm131.claim = clm120.claim AND
						   clm131.clmant = clm120.clmant AND
						   clm131.clitem = clm120.clitem
					LEFT JOIN  AW_SRC.premium_singapore.uwm301 AS uwm301  
					        ON  uwm301.policy = clm100.policy 
							AND clm100.rencnt = uwm301.rencnt 
							    AND clm100.endcnt = uwm301.endcnt 
								AND clm100.riskgp = uwm301.riskgp 
								AND clm100.riskno = uwm301.riskno
								AND clm100.itemno = uwm301.itemno
								AND ISNULL(uwm301.deleted_flag,0) = 0
			 WHERE EXISTS (SELECT   1 FROM  AW_STG.GIA.[Gears_Policy_Data_Stage] AS e WHERE e.policyNumber = CONCAT(clm100.policy,'-',clm100.rencnt) )  
			       AND clm120.loss IN ('BO','CT', 'FR','KK','LO','OD' ,'PA'  ,'TB','TF', 'TP','WS' )
			 GROUP BY CLM100.claim,
					clm100.policy
					,CLM102.clstat,
					CASE WHEN  clm120.loss = 'OD' OR clm120.loss = 'KK' OR clm120.loss = 'TF' OR clm120.loss = 'LO' OR clm120.loss = 'CT'OR clm120.loss = 'FR'OR clm120.loss = 'PA' THEN 'OD'
							WHEN clm120.loss = 'WS' THEN 'W/S'
							WHEN clm120.loss = 'TB' THEN 'BI'
							WHEN clm120.loss = 'TP' OR clm120.loss = 'BO' THEN 'TP'
						ELSE 'TPFT'
						END,
					clm100.losdat,
					IIF(clm120.loss ='WS','('+clm110.clmveh+') ','')+TRIM(TRIM(clm100.loss1) + ' ' + TRIM(clm100.loss2) + ' ' + TRIM(clm100.loss3))
					,ISNULL(uwm301.vehreg,clm110.clmveh)
				)
		INSERT INTO 
		AW_STG.gia.[Gears_claims_Data_Stage]
		(claimNumber,
		claimTypeCode,
		claimYear,
		accidentDate,
		claimStatusCode,
		IncurredAmount,
		liabilityCode,
		liabilityPercent,
		claimDescription,
		policyNumber,
		vehicleNumber,
		claimSource
		)
				SELECT
					c.claim  AS claimNumber,
					C.claimTypeCode AS claimTypeCode,
					YEAR(c.losdat) AS ClaimYear,
					CONVERT(VARCHAR,c.losdat,103) AS accidentDate,
					C.claimStatusCode AS claimStatusCode,
					CAST(C.incurredAmount AS DECIMAL(15,2)) AS incurredAmount,
					NULL AS liabilityCode,
					NULL AS liabilityPercent,
					C.claimDescription AS claimDescription,
					C.policy,
					C.vehreg AS vehicleNumber,
					'PREMIUM' AS claimSource
				FROM premiumclaims C;
				;

			/*------------------------------------------------------------------------------------------EBAO CLAIMS--------------------------------------------------------*/
 				;WITH cte_ebaoclaims 	AS 
				(
				 SELECT     CLAIM.claim_no,
				            CLAIM.policy_no AS policy_no,
							CASE WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'V' AND ITEM.coverage_name LIKE '%WINDSCREEN%' THEN 'W/S'
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'V' THEN 'OD'		
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'O' THEN 'OD'	
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'P' THEN 'OD'	
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'I' THEN 'OD'
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' THEN 'OD'										
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_02' AND SUBCLAIM.damage_type = 'I' THEN 'BI'
								 WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_02' THEN 'TP'
							 END AS ClaimTypeCode,
							--we first convert the outstanding_changed value to USD and then convert that value to SGD if the reserve currency is not already SGD
						    SUM( ISNULL([RESERVE_HISTORY].[outstanding_changed]* (CASE WHEN [RESERVE].[currency_code] = 'SGD' THEN  1 ELSE IIF([RESERVE].[currency_code] = 'USD', 1, [FXBase].[exchange_rate_to_local_cur]) / FXCCYsgd.[exchange_rate_to_local_cur] END),0) 
								 
							   )AS IncurredAmount,
							accident_time,
							CASE WHEN CS.status_name IN ('Settled','Closed') THEN 'CLD' ELSE  'O/S' END AS claimStatusCode,			
							TRIM(REPLACE(REPLACE(CLAIM.accident_desc, CHAR(13), ''), CHAR(10), '')) AS accident_desc,
							REPLACE([INSURED].[registration_no],' ','') AS vehreg
						FROM AW_SRC.EBAO.claim_t_clm_case AS CLAIM
						LEFT JOIN AW_SRC.ebao.claim_t_clm_case_status CS ON CLAIM.region_source = CS.region_source 
						                                                    AND CLAIM.case_status = CS.status_code
						LEFT JOIN AW_SRC.EBAO.claim_t_clm_object AS SUBCLAIM
							ON CLAIM.CASE_ID = SUBCLAIM.CASE_ID  
							AND CLAIM.region_source = SUBCLAIM.region_source 
						LEFT JOIN AW_SRC.ebao.claim_T_CLM_POLICY AS POLICY
										ON POLICY.CASE_ID = CLAIM.CASE_ID	
										AND POLICY.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.[vw_all_claim_t_clm_pol_insured]  AS INSURED
							ON INSURED.insured_id = SUBCLAIM.insured_id
							AND Insured.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.EBAO.claim_t_clm_item AS ITEM	
						   ON  SUBCLAIM.OBJECT_ID = ITEM.OBJECT_ID 
						   AND SUBCLAIM.region_source = ITEM.region_source 
						LEFT JOIN AW_SRC.EBAO.claim_t_clm_reserve AS RESERVE ON RESERVE.ITEM_ID = ITEM.ITEM_ID AND RESERVE.region_source = ITEM.region_source 
						LEFT JOIN AW_SRC.EBAO.claim_t_clm_reserve_type AS RESERVE_TYPE
								ON RESERVE_TYPE.RESERVE_TYPE_CODE = RESERVE.RESERVE_TYPE AND RESERVE_TYPE.region_source = RESERVE.region_source
						LEFT JOIN AW_SRC.EBAO.claim_t_clm_reserve_his AS RESERVE_HISTORY
								ON RESERVE_HISTORY.ITEM_ID = RESERVE.ITEM_ID
							   AND RESERVE_HISTORY.RESERVE_TYPE = RESERVE.RESERVE_TYPE
								AND RESERVE_HISTORY.region_source = RESERVE.region_source

						LEFT JOIN AW_SRC.ebao.vw_all_claim_t_pub_FXRate AS  FXCCYsgd 
						ON 
							FXCCYsgd.src_currency_code = 'SGD' AND  
							CAST([RESERVE_HISTORY].[update_time] AS DATE) >= FXCCYsgd.effective_date  
							AND CAST([RESERVE_HISTORY].[update_time] AS DATE) < FXCCYsgd.NextEffectiveDate 
							AND FXCCYsgd.region_source=[RESERVE_HISTORY].region_source
						LEFT JOIN AW_SRC.ebao.vw_all_claim_t_pub_FXRate FXBase 
							ON FXBase.src_currency_code =[RESERVE].[currency_code]
							AND CAST([RESERVE_HISTORY].[update_time] AS DATE) >= FXBase.effective_date 
							AND CAST([RESERVE_HISTORY].[update_time] AS DATE) < FXBase.NextEffectiveDate 
							AND FXBase.region_source=[RESERVE_HISTORY].[region_source]
						WHERE CLAIM.region_source = 1 --SG only
						AND CAST(claim.product_code AS VARCHAR(20))<> '2020401' --EXCLUDE PRODUCT_TYPE_CODE <> 'GNRC'	  AND PRODUCT.PRODUCT_DESC <> 'GENERIC PRODUCT'
						AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL', 'REJECTED','REJECT')
						AND SUBCLAIM.STATUS_CODE IS NOT NULL
						AND CLAIM.product_line_code = '17' --Motor
						 AND EXISTS (SELECT   1 FROM  AW_STG.GIA.[Gears_Policy_Data_Stage] AS e WHERE e.policyNumber = REPLACE(POLICY.aw_policy_id,'_','-') )   
						GROUP BY CLAIM.claim_no,accident_time,CS.status_name,accident_desc,	SUBCLAIM.subclaim_type,SUBCLAIM.damage_type,ITEM.coverage_name,CLAIM.policy_no,[INSURED].[registration_no]
			)
		INSERT INTO 
		AW_STG.gia.[Gears_claims_Data_Stage]
		(claimNumber,
		claimTypeCode,
		claimYear,
		accidentDate,
		claimStatusCode,
		IncurredAmount,
		liabilityCode,
		liabilityPercent,
		claimDescription,
		policyNumber,
		vehicleNumber,
		claimSource
		)
		SELECT
		cv.claim_no AS claimNumber,
		ClaimTypeCode AS claimTypeCode,
		 YEAR(accident_time) AS ClaimYear,
		CONVERT(VARCHAR,accident_time,103) AS accidentDate,
		claimStatusCode,
		CAST(SUM(cv.IncurredAmount) AS DECIMAL(15,2)) AS incurredAmount,
		NULL AS liabilityCode,
		NULL AS liabilityPercent,
		accident_desc AS claimDescription,
		cv.policy_no AS policyNumber,
		CV.vehreg AS vehicleNumber,
		'EBAO' AS claimSource
		FROM cte_ebaoclaims cv
		GROUP BY cv.claim_no,accident_time,claimStatusCode,ClaimTypeCode,accident_desc,cv.policy_no,CV.vehreg;


UPDATE AW_STG.gia.[Gears_claims_Data_Stage] 
SET HashKey = CAST(HASHBYTES
             ('MD5',CONCAT_WS('-',   
					[claimNumber],
                    [claimTypeCode],
					[claimYear],
					[accidentDate],
					[claimStatusCode],
					[IncurredAmount],
					[liabilityCode],
					[liabilityPercent],
					[claimDescription],
					[policyNumber],
					[vehicleNumber],
					[claimSource]
				)
		) AS VARCHAR(32));
/*******************checks*****************************/
--1.claimYear should be no earlier than the year in accidentDate
IF EXISTS (
SELECT claimNumber,claimTypeCode,*
FROM AW_STG.GIA.Gears_Claims_Data_Stage
WHERE claimYear < YEAR(convert(datetime, accidentDate, 103))
)
BEGIN
RAISERROR('GEARS Claims Load: claimYear should be no earlier than the year in accidentDate!', 16, 1);
END
    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;


