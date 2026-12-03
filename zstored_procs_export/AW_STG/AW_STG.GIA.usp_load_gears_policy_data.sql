-- Database: AW_STG
-- Schema: GIA
-- Procedure: usp_load_gears_policy_data


CREATE PROCEDURE gia.usp_load_gears_policy_data @days_tostage INT = 1095
AS
SET NOCOUNT ON;
/*************************************************************************************************
**
** 2025/03 Punna Reddy - Initial version
** 2025/06 Punna Reddy - Revamped NCD CDPAPAC-1826
** 2025/07 Punna Reddy - Exception Handling Blnak NRIC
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

	IF OBJECT_ID('TEMPDB..#postacqpols') IS NOT NULL
	DROP TABLE #postacqpols;

		--policy data--
		SELECT  DISTINCT
				p.policy AS policy ,
				p.rencnt AS rencnt ,
				MAX(p.endcnt) OVER (PARTITION BY p.policy,p.rencnt) AS endcnt_latest
 	     INTO #postacqpols
        FROM    AW_SRC.premium_singapore.uwm100 p
        WHERE p.dept = 'V'--Motor
			AND (CASE WHEN p.endcnt =0 AND p.releas =0 THEN 0 ELSE 1 END) = 1
			AND (ISNULL(p.comdat, p.trndat) >= '2015-04-01'  OR p.trndat >= '2015-04-01' OR p.expdat >= '2015-04-01' )
			AND p.branch = 'SB'
			AND ISNULL(p.deleted_flag,0) = 0
			AND p.trndat <= GETDATE()
			AND (p.trndat >= DATEADD(DAY,-@days_tostage, GETDATE()) OR p.reldat > DATEADD(DAY,-@days_tostage, GETDATE()));
				

		
		--incoming PREMIUM claims policies--
		INSERT INTO #postacqpols
		(policy,rencnt,endcnt_latest)
		SELECT  DISTINCT  
				c.policy ,  
				c.rencnt ,
				MAX(sp.endcnt) OVER (PARTITION BY c.policy,c.rencnt) AS endcnt_latest
		FROM    AW_SRC.premium_singapore.clm100 c  
				INNER JOIN AW_SRC.premium_singapore.uwm100 sp ON sp.policy= c.policy AND sp.rencnt = c.rencnt AND sp.releas=1
		WHERE	sp.dept = 'V'--Motor
				AND (
					EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp WHERE c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE()))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr WHERE c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE()))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm102 cs WHERE c.claim = cs.claim AND CAST(ISNULL(cs.stdat,cs.entdat) AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE()))
					OR CAST(c.entdat AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE())
				)
				AND NOT EXISTS (SELECT 1 FROM #postacqpols pa WHERE pa.policy = c.policy AND pa.rencnt = c.rencnt)
				AND ISNULL(sp.deleted_flag,0) = 0;
		
		--incoming Arrow claims policies--
		INSERT INTO #postacqpols
		(policy,rencnt,endcnt_latest)
		SELECT  DISTINCT  
				sp.policy ,  
                sp.rencnt ,
				MAX(sp.endcnt) OVER (PARTITION BY sp.policy,sp.rencnt) AS endcnt_latest
		FROM    AW_SRC.ebao.claim_T_CLM_CASE AS CLAIM
				LEFT JOIN AW_SRC.ebao.claim_T_CLM_OBJECT AS SUBCLAIM
				ON SUBCLAIM.CASE_ID = CLAIM.CASE_ID
				AND SUBCLAIM.region_source = CLAIM.region_source		
				LEFT JOIN AW_SRC.ebao.claim_T_CLM_POLICY AS POLICY
						ON POLICY.CASE_ID = CLAIM.CASE_ID	
						AND POLICY.region_source = CLAIM.region_source
				INNER JOIN AW_SRC.premium_singapore.uwm100 sp ON CONCAT(sp.policy,'_',sp.rencnt) = POLICY.aw_policy_id AND sp.releas=1
				WHERE sp.dept = 'V'--Motor
					AND CLAIM.region_source = 01 
					AND CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401' 
					AND SUBCLAIM.STATUS_CODE IS NOT NULL
					AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')		
					AND CLAIM.product_line_code = '17' --Motor
					AND ISNULL(sp.deleted_flag,0) = 0
					AND (
						CAST(CLAIM.insert_time AS DATE) >= DATEADD(day,-@days_tostage, GETDATE())
						OR CAST(CLAIM.update_time AS DATE) >= DATEADD(day,-@days_tostage, GETDATE())
						OR CAST(CLAIM.status_change_time AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE())
						OR CAST(SUBCLAIM.insert_time AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE())
						OR CAST(SUBCLAIM.update_time AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE())
						OR CAST(SUBCLAIM.status_change_time AS DATE) >= DATEADD(DAY,-@days_tostage, GETDATE())
					)	AND NOT EXISTS (SELECT 1 FROM #postacqpols pa WHERE pa.policy = sp.policy AND pa.rencnt = sp.rencnt);

CREATE CLUSTERED INDEX IX_p ON #postacqpols(policy,rencnt);

BEGIN TRANSACTION; 
		
	TRUNCATE TABLE AW_STG.gia.[Gears_Policy_Data_Stage];

	;;WITH policy_data AS 
		(
		SELECT uwm100.policy,
			   uwm100.rencnt,
			   uwm100.endcnt,
			   uwm301.vehreg,
			   uwm301.vehcom AS startDate,
			   ISNULL(uwm301.vehexp,uwm100.expdat) AS endDate,
			   IIF(uwm100.tranty = 'C' OR uwm100.polsta = 'CA',uwm100.enddat,NULL)  AS cancellationDate,
			   uwm100.name1 AS insuredName,
			   uwm100.icno AS nric,
			   IIF(xmm031.flepol='Y' AND (xmm031.poltyp LIKE '%F%' OR uwm301.flt_disc <> 0.0),1,0) AS isFleet,
			   IIF(xmm031.flepol='Y' AND (xmm031.poltyp LIKE '%F%' OR uwm301.flt_disc <> 0.0)AND ISNULL(uwd132.ncdProtector,'N') ='N',NULL,uwm301.ncbper) AS existingNcd,
			   CASE ---Renewalncd - xmm104.ncbper / uwm301.ncbper based on following conditions.
			        WHEN xmm031.flepol = 'Y' AND xmm031.poltyp LIKE '%F%' AND ISNULL(uwd132.ncdProtector,'N') = 'N' THEN NULL --Fleet policies should not have NCD values
					WHEN xmm031.flepol = 'Y' AND uwm301.flt_disc <> 0.0   AND ISNULL(uwd132.ncdProtector,'N') = 'N' THEN NULL --Fleet policies should not have NCD values
					WHEN prclms.policy_no IS NULL AND arclms.policy_no IS NULL AND uwm100.prvpol = '' THEN uwm301.ncbper--To transmit Renewal NCD as same value as the Current NCD on the onset if there is NO claim
					WHEN prclms.policy_no IS NULL AND arclms.policy_no IS NULL THEN ISNULL(xmm104.ncbper , uwm301.ncbper )
					WHEN ISNULL(prclms.nv_cnt_loss,0)+ISNULL(arclms.nv_cnt_loss,0) = ISNULL(prclms.nv_cntws,0)+ISNULL(arclms.nv_cntws,0) AND uwm100.poltyp IN ( 'VPI', 'VFPI', 'VPS', 'VFPS') THEN ISNULL(xmm104.ncbper , uwm301.ncbper )  --absolute windscreen 
					WHEN ISNULL(prclms.nv_cnt_loss,0)+ISNULL(arclms.nv_cnt_loss,0)  = ISNULL(prclms.nv_cntws,0)+ISNULL(arclms.nv_cntws,0) AND ISNULL(prclms.nv_cntws,0)+ISNULL(arclms.nv_cntws,0) < 3 THEN ISNULL(xmm104.ncbper , uwm301.ncbper )  --If claim is absolute windscreen and less than 3(claim count) 
					WHEN ISNULL(prclms.nv_cnt_loss,0)+ISNULL(arclms.nv_cnt_loss,0)  = ISNULL(prclms.nv_cntws,0)+ISNULL(arclms.nv_cntws,0) AND ISNULL(prclms.nv_cntws,0)+ISNULL(arclms.nv_cntws,0) >= 3 AND uwm100.poltyp NOT IN ('VPI', 'VFPI', 'VPS', 'VFPS') THEN   ----If claim is absolute windscreen and if greater than or equals 3(claim count)
																																																						CASE WHEN ISNULL(prclms.class,arclms.class) IN ( 'VPC' , 'VFP') THEN IIF(uwm301.ncbper - 30 <0, 0, uwm301.ncbper - 30  ) 
																																																								WHEN ISNULL(prclms.class,arclms.class) LIKE 'V%' AND ISNULL(prclms.class,arclms.class) NOT IN ('VPC', 'VFP') THEN IIF(uwm301.ncbper - 20  < 0, 0, uwm301.ncbper - 20   ) 								
																																																							END 
					ELSE  --not absolute windscreen (clm120.loss NE "WS") and not absolute kk claim 
					CASE WHEN ISNULL(prclms.class,arclms.class) IN ( 'VPC' , 'VFP') THEN IIF(uwm301.ncbper - 30 <0, 0, uwm301.ncbper - 30  ) 
																WHEN ISNULL(prclms.class,arclms.class) LIKE 'V%' AND ISNULL(prclms.class,arclms.class) NOT IN ('VPC', 'VFP') THEN IIF(uwm301.ncbper - 20  <0, 0, uwm301.ncbper - 20   ) 
																ELSE ISNULL(xmm104.ncbper , uwm301.ncbper )
															END 
				END AS renewalNcd,
			ISNULL(uwd132.ncdProtector,'N') AS ncdProtector,
			CASE WHEN uwm100.polsta = 'IF' AND uwm100.expdat >= GETDATE() THEN 'ACT'
                 WHEN uwm100.polsta = 'CA' THEN 'CAN'
                 ELSE 'LAP' END AS PolicyStatusCode,
			   ROW_NUMBER() OVER (PARTITION BY uwm100.POLICY,
											   uwm100.rencnt,
											   uwm301.vehreg
								   ORDER BY uwm301.endcnt DESC,
								            xmm104.efdate desc
								 ) AS rn
				FROM AW_SRC.premium_singapore.uwm100 AS uwm100
					LEFT JOIN AW_SRC.premium_singapore.uwm301 uwm301
						ON uwm301.POLICY = uwm100.POLICY
						   AND uwm301.rencnt = uwm100.rencnt
						   AND uwm301.endcnt = uwm100.endcnt
					LEFT JOIN AW_SRC.premium_singapore.uwm120 AS uwm120
						ON uwm100.policy = uwm120.policy
						   AND uwm100.rencnt = uwm120.rencnt
						   AND uwm100.endcnt = uwm120.endcnt
						   AND uwm301.riskgp = uwm120.riskgp
						   AND uwm301.riskno = uwm120.riskno
					LEFT JOIN AW_SRC.premium_singapore.uwm130 AS uwm130
						ON uwm130.policy = uwm120.policy
						   AND uwm130.rencnt = uwm120.rencnt
						   AND uwm130.endcnt = uwm120.endcnt
						   AND uwm130.riskgp = uwm120.riskgp
						   AND uwm130.riskno = uwm120.riskno
						   AND uwm130.itemno = uwm301.itemno						   
				           AND ISNULL(uwm130.deleted_flag, 0) = 0
					LEFT JOIN aw_SRC.premium_singapore.xmm031 AS xmm031 ON  xmm031.poltyp = uwm100.poltyp
					LEFT JOIN AW_src.premium_singapore.xmm016 AS xmm016 ON xmm016.class = uwm120.class   
					LEFT JOIN (SELECT DISTINCT uwd132.policy,uwd132.rencnt,uwd132.endcnt,uwd132.riskgp,uwd132.riskno,uwd132.itemno,CASE WHEN bencod IN ( 'NCBA','NCBF','NCBP','NCBS') THEN 'Y' ELSE 'N' END AS ncdProtector
	                               FROM aw_SRC.premium_singapore.uwd132 AS uwd132 
	                                WHERE ISNULL(uwd132.deleted_flag,0) = 0 
									AND uwd132.bencod IN ( 'NCBA','NCBF','NCBP','NCBS')
									) AS uwd132 ON  
							uwd132.policy = uwm130.policy 
					        AND uwd132.rencnt = uwm130.rencnt
							AND uwd132.endcnt = uwm130.endcnt
							AND uwd132.riskgp = uwm130.riskgp
							AND uwd132.riskno = uwm130.riskno
							AND uwd132.itemno = uwm130.itemno
							--AND uwm130.fptr03 = uwd132.fptr 
					LEFT JOIN AW_src.premium_singapore.uwm131 AS uwm131 ON 
							uwm131.policy = uwm100.prvpol AND
							uwm131.rencnt = uwm301.rencnt AND
							uwm131.riskgp = uwm301.riskgp AND
							uwm131.riskno = uwm301.riskno AND
							uwm131.itemno = uwm301.itemno
				   LEFT JOIN AW_src.premium_singapore.xmm104 AS xmm104 ON
							xmm104.tariff = uwm301.tariff AND
							xmm104.class  =  uwm120.class 
							AND xmm104.covcod =  CASE WHEN uwm131.ovrcov = 1 THEN uwm131.covcod
													  WHEN ( YEAR(uwm100.comdat) - uwm301.reg_yr)>0 AND  (YEAR(uwm100.comdat) - uwm301.reg_yr) >= xmm016.vehage AND uwm301.covcod = 'C'  THEN 'T' 
														   ELSE uwm301.covcod  
													  END 
							AND xmm104.ncbyrs =   CASE WHEN  uwm131.policy IS NOT NULL AND uwm131.ovrncb = 1 THEN  uwm131.ncbyrs
													   WHEN uwm131.policy IS NOT NULL AND uwm131.ovrncb <> 1 THEN  uwm301.ncbyrs + 1
													   WHEN uwm301.retncb = 1 THEN uwm301.ncbyrs
														ELSE uwm301.ncbyrs + 1
												  END 
							AND  xmm104.efdate <= uwm100.comdat
					LEFT JOIN (	
								SELECT POLICY.aw_policy_id,CLAIM.policy_no AS policy_no,
								INSURED.insured_name ,
								SUBCLAIM.insured_id_one,
								SUBCLAIM.business_class AS class,
								COUNT(DISTINCT CLAIM.case_id ) nv_cntclm,
								COUNT(DISTINCT SUBCLAIM.object_id ) nv_cnt_loss, 
								COUNT(CASE WHEN SUBCLAIM.subclaim_type = 'SUB_MTRSG_01' AND SUBCLAIM.damage_type = 'V' AND ITEM.coverage_name LIKE '%WINDSCREEN%' THEN SUBCLAIM.object_id END) AS nv_cntws
								FROM AW_SRC.ebao.claim_T_CLM_CASE AS CLAIM
								LEFT JOIN AW_SRC.ebao.claim_T_CLM_OBJECT AS SUBCLAIM
								ON SUBCLAIM.CASE_ID = CLAIM.CASE_ID
								AND SUBCLAIM.region_source = CLAIM.region_source		
								LEFT JOIN AW_SRC.ebao.claim_T_CLM_POLICY AS POLICY
										ON POLICY.CASE_ID = CLAIM.CASE_ID	
										AND POLICY.region_source = CLAIM.region_source
								LEFT JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED ON INSURED.insured_id = SUBCLAIM.insured_id AND Insured.region_source = SUBCLAIM.region_source
								LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM ON ITEM.object_id = SUBCLAIM.object_id AND ITEM.region_source = SUBCLAIM.region_source
								WHERE CLAIM.region_source = 01 
								AND CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401' 
								AND SUBCLAIM.STATUS_CODE IS NOT NULL
								AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')		
								AND CLAIM.product_line_code = '17' --Motor
								GROUP BY POLICY.aw_policy_id,CLAIM.policy_no ,	INSURED.insured_name ,	SUBCLAIM.insured_id_one,	SUBCLAIM.business_class

								)arclms ON arclms.aw_policy_id = CONCAT(uwm301.policy,'_',uwm301.rencnt)
								             AND TRY_CAST(arclms.insured_name AS INT) = uwm301.riskgp 
											 AND TRY_CONVERT(INT, arclms.insured_id_one) = uwm301.riskno
					LEFT JOIN (SELECT clm100.policy AS  policy_no,clm100.rencnt,clm100.riskgp,clm100.riskno,COUNT(DISTINCT  clm100.claim)  nv_cntclm,COUNT( clm120.loss) nv_cnt_loss, COUNT(CASE WHEN Clm120.loss = 'WS' THEN 1 END) AS nv_cntws,clm100.class
									FROM AW_SRC.premium_singapore.clm100 AS clm100
									LEFT JOIN AW_SRC.premium_singapore.Clm120 AS Clm120
									ON clm100.claim = clm120.claim
									WHERE clm100.dept = 'V'--MOTOR
									GROUP BY clm100.policy,clm100.rencnt,clm100.riskgp,clm100.riskno,clm100.class
								) AS prclms ON prclms.policy_no = uwm301.policy 		
								             AND prclms.rencnt = uwm301.rencnt 
											 AND prclms.riskgp = uwm301.riskgp 
											 AND prclms.riskno = uwm301.riskno
			WHERE ISNULL(uwm100.deleted_flag, 0) = 0
				  AND ISNULL(uwm301.deleted_flag, 0) = 0 
				  AND ISNULL(uwm120.deleted_flag, 0) = 0
				  AND UWM100.releas =1 
				  AND uwm100.tranty IN ( 'N', 'R', 'E', 'T', 'C' )--new, renew, endorse, transfer, cancel
				  AND EXISTS(SELECT 1 FROM #postacqpols AS pp WHERE pp.policy = uwm100.policy AND PP.rencnt = UWM100.rencnt  AND PP.endcnt_latest = UWM100.endcnt ) --Latest Renewed policy
		
				)
		INSERT INTO AW_STG.gia.[Gears_Policy_Data_Stage]
		(policyNumber,
		vehicleNumber,
		startDate,
		endDate,
		cancellationDate,
		insuredName,
		nric,
		isFleet,
		existingNcd,
		renewalNcd,
		ncdProtector,
		remark,
		PolicyStatusCode
		)
	  
		SELECT 
		CONCAT_WS('-',pols.policy,pols.rencnt) AS policyNumber,
		REPLACE(pols.vehreg, ' ', '') AS vehicleNumber,
		CONVERT (VARCHAR(10),  pols.startDate, 103) AS startDate,
		CONVERT (VARCHAR(10),  pols.endDate, 103) AS endDate,
		CONVERT (VARCHAR(10),  pols.cancellationDate, 103) AS cancellationDate,
		pols.insuredName,
		pols.nric,
		pols.isFleet,
		pols.existingNcd,
		pols.renewalNcd,
		pols.ncdProtector,
		NULL AS remark,
		PolicyStatusCode AS PolicyStatusCode
		FROM policy_data AS pols
		WHERE  pols.rn = 1;


UPDATE AW_STG.gia.[Gears_Policy_Data_Stage] 
SET HashKey = CAST(HASHBYTES
             ('MD5',CONCAT_WS('-',    
					[policyNumber],
					[vehicleNumber],
					[startDate],
					[endDate],
					[cancellationDate],
					[insuredName],
					[nric],
					[isFleet],
					[existingNcd],
					[renewalNcd],
					[ncdProtector],
					[remark]
				)
		) AS VARCHAR(32));

/*******************checks*****************************/
--1.startDate should be no later than endDate and cancellationDate (if available)
IF EXISTS (
		SELECT 1
		FROM AW_STG.GIA.Gears_Policy_Data_Stage
		WHERE (convert(datetime, startDate, 103) > convert(datetime, endDate, 103)
		  OR  (convert(datetime, startDate, 103) > convert(datetime, cancellationDate, 103) AND cancellationDate IS NOT null)
		   )
      )
BEGIN
RAISERROR('GEARS Policy Load: StartDate should be no later than endDate and cancellationDate (if available)!', 16, 1);
END
--2.Reduced NCD should be transmitted for policies with NCD protector. 
IF EXISTS (
		SELECT 1
		FROM AW_STG.GIA.Gears_Policy_Data_Stage
		WHERE ncdProtector = 'Y'
		AND renewalNcd IS NULL
      )
BEGIN
RAISERROR('GEARS Policy Load: Reduced NCD should be transmitted for policies with NCD protector. !', 16, 1);
END
IF EXISTS (
		SELECT 1
		FROM AW_STG.GIA.Gears_Policy_Data_Stage
		WHERE trim(nric) = ''
		   )
BEGIN

INSERT INTO AW_STG.GIA.[Gears_Policy_Exceptions]
		(
			[policyNumber],
			[vehicleNumber],
			[startDate],
			[endDate],
			[cancellationDate],
			[insuredName],
			[nric],
			[isFleet],
			[existingNcd],
			[renewalNcd],
			[ncdProtector],
			[remark],
			[PolicyStatusCode],
			[HashKey]
		)
		SELECT policyNumber,
               vehicleNumber,
               startDate,
               endDate,
               cancellationDate,
               insuredName,
               nric,
               isFleet,
               existingNcd,
               renewalNcd,
               ncdProtector,
               remark,
               PolicyStatusCode,
               HashKey
		FROM AW_STG.GIA.Gears_Policy_Data_Stage p
		WHERE trim(nric) = ''
		AND NOT EXISTS (SELECT 1 FROM AW_STG.GIA.[Gears_Policy_Exceptions] e 
         WHERE p.policyNumber = e.policyNumber
           AND p.vehicleNumber = e.vehicleNumber
		   AND p.startDate = e.startDate
		   )
		   ;

DELETE p FROM AW_STG.GIA.Gears_Policy_Data_Stage p WHERE trim(nric) = '' ;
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


