-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: audit_premium_hk_source_values



CREATE PROCEDURE [premium_hk].[audit_premium_hk_source_values]
AS /*****************************************************************************
	**		Name:	premium_hk.audit_premium_hk_source_values
	**		Desc:	Writes only the premium (AAO source system) premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by 
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/02/2018  Punna Reddy  Initial development. 
  **      13/11/2019  ANBARASAN    Convert value into Local currency
  		  15/05/2020  Punna Reddy    Add procede numbers for ceded metrics into source audits
		  12/12/2020  Iryna Deina    		Move SG logic of procede numbers for ceded metrics to proc [dbo].[audit_premium_ceded_procede]	
		  20/03/2025  Colin Daley	exclude novated policies (project Gold)
	******************************************************************************/

   
    SET NOCOUNT ON;

    DECLARE 
		@vs_process_name	VARCHAR(100) ,
        @vn_max_event_id	BIGINT ,
        @vdt_process_start_datetime	DATETIME = GETDATE() ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed	BIGINT ,
        @vs_user_message	VARCHAR(8000) ,
        @vs_user_message2	VARCHAR(8000) ,
        @vn_error			INT ,
        @vn_error_severity	INT ,
        @vn_error_state		INT ,
        @vs_object_name		VARCHAR(50); 
		
	--Premium HK measures HK
    DECLARE @PRE_Premium_HK			MONEY = 0;
    DECLARE @PRE_Commission_HK		MONEY = 0;	
    DECLARE @PRE_Brokerage_HK		MONEY = 0;
	
    DECLARE @PRE_CededPremium_HK	MONEY = 0;
    DECLARE @PRE_CededBrokerage_HK	MONEY = 0;
    DECLARE @PRE_CededCommission_HK	MONEY = 0;

    DECLARE @PRE_GrossPaidClaim_HK	MONEY = 0;
    DECLARE @PRE_GrossReserve_HK	MONEY = 0;

    DECLARE @PRE_CededPaidClaim_HK	MONEY = 0;
    DECLARE @PRE_CededReserve_HK	MONEY = 0;

    --GET the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
    DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
        (
		  measure_key		INT NOT NULL ,
          measure_name		NVARCHAR(100) NOT NULL ,
          known_variance	MONEY NULL ,
          edw_value			MONEY NULL ,
          src_value			MONEY NULL ,
          diff_between_edw_and_src	MONEY NULL
        );
    
    BEGIN TRY
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error getting measure details.';

		--Look up the measure key. Try to ensure we only get one record even if there is more than one marked active (an error in the table)
		--test this for duplicate measures		
		INSERT INTO #MeasureResults
		SELECT DISTINCT
				measure_key		= am.measure_key,
				measure_name	= am.measure_name,
				known_variance	= ISNULL(akv.known_variance, 0),
				edw_value		= 0,
				src_value		= 0 ,
				diff_between_edw_and_src = 0
		FROM    dbo.audit_measure	AS am
				LEFT JOIN dbo.audit_known_variance	AS akv	ON am.measure_key = akv.measure_key
															AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
															AND akv.is_active = 1
		WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
				AND am.is_active = 1
				AND am.measure_name IN (	'PREMIUM Premium Hong Kong',
											'PREMIUM Brokerage Hong Kong',
											'PREMIUM Commission Hong Kong',												
											'PREMIUM Ceded Premium Hong Kong',
											'PREMIUM Ceded Brokerage Hong Kong',
											'PREMIUM Ceded Commission Hong Kong',											
											'PREMIUM Gross Loss ALAE Paid Hong Kong',
											'PREMIUM Gross Loss ALAE Reserves Hong Kong',											
											'PREMIUM Ceded Loss ALAE Paid Hong Kong',
											'PREMIUM Ceded Loss ALAE Reserves Hong Kong'
											);									
    
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error calculating audit values.';
    
		/*---------------------------------Premium HK Source Audits---------------------------------*/
		IF OBJECT_ID('tempdb.dbo.#clmentry') IS NOT NULL
		DROP TABLE #clmentry;

		SELECT  DISTINCT
				c.claim ,
				c.policy ,
				c.rencnt
		INTO	#clmentry
		FROM    AW_SRC.premium_hongkong.clm100_delta AS c
		WHERE	
				(  EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm130_delta AS gp WHERE c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01' AND gp.archived = 0)
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm131_delta AS gr WHERE c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01'AND gr.archived = 0)
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm301_delta AS cp WHERE c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01'AND cp.archived = 0)
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm300_delta AS cr WHERE c.claim = cr.claim AND CAST(cr.entdat AS DATE) >='2015-04-01')
				OR CAST(c.entdat AS DATE) >= '2015-04-01'
				)
		AND c.archived = 0
		AND EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.uwm100_delta AS sp WHERE sp.policy= c.policy AND sp.rencnt = c.rencnt AND sp.releas=1 AND sp.archived = 0 ) 

						
		IF EXISTS ( SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#pa_data') )
		DROP TABLE #pa_data;

		SELECT  DISTINCT a.policy,a.rencnt 
		INTO	#pa_data 
		FROM 	(SELECT policy,rencnt,p.comdat,p.expdat,p.polsta,p.trndat,p.endcnt,
						RANK() OVER (PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC) AS is_current 
						FROM AW_SRC.premium_hongkong.uwm100_delta AS p
				 WHERE  (CASE WHEN endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1 --include only released policies;	  --post acquisition policies
						AND p.archived = 0
						AND p.tranty != 'Z'
						AND p.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies)
						AND p.policy NOT IN (SELECT policy COLLATE DATABASE_DEFAULT FROM EDW_PREPROD..LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE WHERE Novated_Policy_Flag = 'Novated')
						AND (1=1
							OR EXISTS (SELECT 1 FROM #CLMENTRY copen WHERE p.policy = copen.policy AND copen.rencnt = p.rencnt)
							)
				  AND p.trndat >= '2015-04-01'
				) a
				WHERE a.is_current =1  

		CREATE INDEX temp ON #pa_data(policy,rencnt);

		-- gross uw amounts
		/* Change it to local currency multiply by AW_SRC.premium_hongkong.uwm100_delta.curate*/
		SELECT  
				@PRE_Premium_HK	   =SUM((CASE WHEN p.dir_ri = 1 THEN r.prem_r + r.com2_r	ELSE r.prem_r END)*p.curate) ,
				@PRE_Commission_HK =SUM((CASE WHEN p.dir_ri = 1 THEN r.com3_r + com4_r ELSE r.com2_r +r.com3_r + com4_r END)*p.curate),
				@PRE_Brokerage_HK =SUM(r.com1_r*p.curate) 

		FROM    AW_SRC.premium_hongkong.uwm100_delta	AS p
				INNER JOIN #pa_data	AS pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
				LEFT  JOIN AW_SRC.premium_hongkong.uwm120_delta AS r ON r.policy = p.policy AND r.rencnt = p.rencnt AND r.endcnt = p.endcnt 
		WHERE	p.archived= 0
				AND r.archived = 0
				AND p.releas = 1
				AND p.trndat >= '2015-04-01' 

		-- ceded uw amounts
		/* Change it to local currency multiply by AW_SRC.premium_hongkong.uwm100_delta.curate*/		
		SELECT  
				@PRE_CededPremium_HK	=SUM((ROUND(r.ripr * CASE WHEN TPMS.TreatyCode IS NULL THEN 1 ELSE ISNULL(TPMS.ParticipantShareOfWhole,1) END,2) ) *p.curate) ,
				@PRE_CededCommission_HK	=SUM((ROUND((r.ric1 + r.ric2) * CASE WHEN TPMS.TreatyCode IS NULL THEN 1 ELSE ISNULL(TPMS.ParticipantShareOfWhole,1) END,2) )*p.curate) ,
				@PRE_CededBrokerage_HK	= 0.00
		FROM    AW_SRC.premium_hongkong.uwm200_delta AS c
				INNER JOIN AW_SRC.premium_hongkong.uwm100_delta AS p ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt
				INNER JOIN #pa_data pa ON pa.policy=p.policy AND pa.rencnt=p.rencnt
				LEFT JOIN AW_SRC.premium_hongkong.uwd200_delta AS r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND c.csftq = r.csftq AND c.rico = r.rico
				LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS ON TPMS.TreatyCode = c.rico AND TPMS.source_key = 7
		WHERE	p.archived= 0
				AND c.archived = 0
				AND r.archived = 0
				AND c.trndat >= '2015-04-01'
				AND ISNULL(p.releas,0) = 1
				AND r.rico != 'RPQS10'
				AND c.rico NOT IN ('0377430','0377431','0377432','0377433','0377713','0377714','0377715','0377716','0435350','0435351','0469100','0469101','0504106','0504108','0505258','0505259','0541162','0541164','0563391','0563392','0578093','0578095','0628793','0628794','0680537','0680539');-- Exclude treaties EDW-4741--EDW-5289

		/* ************Claims*********** */					
	    IF OBJECT_ID('tempdb.dbo.#coinsurance_reserves') IS NOT NULL
        DROP TABLE #coinsurance_reserves;

		SELECT DISTINCT
		       cr.claim,
			   csftq,
               cr.rico,
			   cr.vcount,
               (cr.risi_p / 100) AS risi_p,
			   (cr.risi_p / 100) AS ORIG_risi_p,
               cr.entdat,
   		       ROW_NUMBER() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.vcount ) AS rn
	    INTO  #coinsurance_reserves 
		FROM  AW_SRC.premium_hongkong.clm300_delta AS cr
		INNER JOIN #clmentry AS C2 ON C2.claim = cr.claim
		INNER JOIN Aw_SRC.premium_hongkong.clm100_delta AS CD ON CD.claim = CR.claim
		INNER JOIN AW_SRC.premium_hongkong.xmm016 AS X ON X.class = cD.class
		WHERE cr.rico IN ('0137605','0434698','BR00388','BR00399','0300740','BR01039')---co ins
		AND CD.class In ('VCC','VCR','VCTL','VCTN','VCTU')
		AND CD.archived = 0
		AND CR.archived = 0
		AND ((ISNULL(CD.undyr,YEAR(CD.losdat)) <= 2004 AND cr.rico IN ( '0137605','0434698','BR00388','BR00399' ) )
			 OR 
			 (ISNULL(CD.undyr,YEAR(CD.losdat)) >= 2005 AND cr.rico IN (  '0137605','0300740','0434698','BR00388','BR00399' ) )
			 OR 
			(ISNULL(CD.undyr,YEAR(CD.losdat)) >= 2005 AND cr.rico IN ( 'BR01039' ) AND X.anlyc1 <> '1281' )
			);

		--cumulative risi_p adjustments
		UPDATE	CR
		SET		cr.risi_p = cr.risi_p - prev.ORIG_risi_p
		FROM	#coinsurance_reserves	AS CR
		LEFT JOIN #coinsurance_reserves AS prev ON  prev.claim = CR.claim
												AND prev.csftq = CR.csftq
												AND prev.rico = CR.rico
												AND prev.rn+1 = CR.rn
		WHERE prev.claim IS NOT NULL;		

		-- gross claims amounts
		;WITH    
		payments
		  AS ( SELECT   p.claim ,
						SUM( ((1 - ISNULL(co_ins.coins_per,0.0)) *p.netl_d)+bamtl) AS c_payment,---p.net_d to p.netl_d /* Added bamtl*/
						SUM(((1 - ISNULL(co_ins.coins_per,0.0)) *p.netl_d)+bamtl) AS r_payment---p.net_d to p.netl_d /* Added bamtl*/
			     FROM   AW_SRC.premium_hongkong.clm130_delta AS p
				  INNER JOIN #CLMENTRY c ON p.claim = c.claim
				  INNER JOIN AW_SRC.Premium_hongkong.clm100_delta AS CD ON CD.claim = c.claim AND CD.archived = p.archived
				  INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = p.clmant AND ci.clitem = p.clitem AND ci.claim = p.claim
				  LEFT  JOIN (SELECT claim,vcount,SUM(risi_p) AS coins_per FROM #coinsurance_reserves GROUP BY claim,vcount) AS co_ins ON co_ins.claim = p.claim 
																																	AND CD.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
			    WHERE  p.releas = 1		
				   AND p.entdat >= '2015-04-01'
				   AND p.trndat >= '2015-04-01'
				   AND p.archived = 0
				   AND ci.archived = 0
				   AND CD.archived = 0
			   GROUP BY p.claim
			 ),
		reserves
		  AS ( SELECT   p.claim ,
						SUM((1 - ISNULL(co_ins.coins_per,0.0)) *p.res) AS c_reserves ---p.res_r to p.res
			   FROM     AW_SRC.premium_hongkong.Clm131_delta p
						INNER JOIN #CLMENTRY c ON p.claim = c.claim
						INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS cd ON cd.claim = p.claim
						INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.claim = p.claim
											   AND ci.clmant = p.clmant
											   AND ci.clitem = p.clitem
						LEFT JOIN (SELECT claim,vcount,SUM(risi_p) AS coins_per FROM #coinsurance_reserves GROUP BY claim,vcount) AS co_ins	ON co_ins.claim = p.claim 
									   AND CD.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
			   WHERE    ISNULL(p.trndat,p.entdat) >= '2015-04-01'
			   AND p.entdat >= '2015-04-01'
			   AND p.archived = 0
			   AND ci.archived = 0
			   AND cd.archived = 0
			   GROUP BY p.claim
			 )
		SELECT 
				@PRE_GrossPaidClaim_HK	=SUM(ISNULL(payments.c_payment,0)) ,
				@PRE_GrossReserve_HK	=SUM(ISNULL(reserves.c_reserves,0) - ISNULL(payments.r_payment,0))
		FROM    #clmentry C
				LEFT JOIN payments ON payments.claim = C.claim COLLATE DATABASE_DEFAULT
				LEFT JOIN reserves ON reserves.claim = C.claim COLLATE DATABASE_DEFAULT
						
		-- ceded claims amounts
		IF OBJECT_ID('tempdb.dbo.#ceded_reserves') IS NOT NULL
		DROP TABLE #ceded_reserves;

		SELECT cr.claim,
				   csftq,
				   cr.rico,
				   cr.vcount,
				   (cr.risi_p / 100) AS risi_p,
				   (cr.risi_p / 100) AS ORIG_risi_p,
					CAST(0.0 AS NUMERIC(18,6)) AS w_risi_p,               
				   entdat,
				   ROW_NUMBER() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.vcount ) AS rn
			INTO #ceded_reserves
			FROM AW_SRC.premium_hongkong.Clm300_delta cr
				INNER JOIN #clmentry c
					ON c.claim = cr.claim 
			WHERE cr.archived = 0;

			--cumulative risi_p adjustments
			UPDATE CR
			SET cr.risi_p = cr.risi_p - prev.ORIG_risi_p
			FROM #ceded_reserves AS CR
			LEFT JOIN #ceded_reserves AS prev
			ON prev.claim = CR.claim
			AND prev.csftq = CR.csftq
			AND prev.rico = CR.rico
			AND prev.rn+1 = CR.rn
			WHERE prev.claim IS NOT NULL;

			--quota share Adjustments
			 ;       WITH cte_w_risp_p AS
			(
						SELECT  claim,SUM( risi_p ) AS sum_risi_p
						FROM #ceded_reserves
						WHERE csftq <> 'W'
						GROUP BY claim
			)
			UPDATE  cr
			SET		w_risi_p =  sum_risi_p 
			FROM #ceded_reserves AS cr 
			INNER JOIN cte_w_risp_p ON cr.claim = cte_w_risp_p.claim 
			WHERE cr.csftq  = 'W';
					
		   CREATE INDEX tempcr ON #ceded_reserves (claim,csftq,rico);

		  ;WITH payments
          AS ( SELECT   p.claim ,
                        SUM(p.ramtl*-1 ) AS c_payment, --ramt to ramtl
						SUM(p.ramtl*-1 ) AS r_payment --ramtr to ramtl
               FROM     AW_SRC.premium_hongkong.Clm301_delta p
			            INNER JOIN #CLMENTRY c ON p.claim = c.claim
						INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = p.clmant
									AND ci.clitem = p.clitem
									AND ci.claim = p.claim
               WHERE    p.trndat >= '2015-04-01' 
			   AND p.entdat >= '2015-04-01'
			   AND p.archived = 0
			   AND ci.archived = 0
			   AND NOT EXISTS (SELECT 1 FROM #coinsurance_reserves AS Coins WHERE Coins.claim = p.claim AND Coins.rico = p.rico)--Exclude Co Insurance claims
               GROUP BY p.claim
             ),
          reserves
          AS ( 
				select
						f.claim,
						SUM(c_reserves) AS c_reserves
				FROM
				(
				 ---loadedbysubq 6
				 	 SELECT	cl3.claim,-1 * (CASE WHEN ced.csftq='W' THEN (1-ced.w_risi_p)*ced.risi_p 
						      ELSE ced.risi_p END)
							  *res AS c_reserves --res_r to res
				 FROM	#ceded_reserves ced
				 INNER JOIN AW_SRC.premium_hongkong.clm131_delta cl3  ON cl3.claim = ced.claim 
				 INNER JOIN #clmentry AS Ce ON Ce.claim = cl3.claim
				 INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim
				INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.claim = cl3.claim
												   AND ci.clmant = cl3.clmant
												   AND ci.clitem = cl3.clitem
				  
		        LEFT JOIN ETL.dbo.day d ON CASE WHEN cl3.trndat > ced.entdat THEN cl3.trndat 
										ELSE ced.entdat END = d.sql_date
            WHERE (
				  cl3.res_r != 0.00
				  OR res != 0.00
			  )
			 AND cl3.archived = 0
			 AND c.archived = 0
			 AND ci.archived = 0
			 AND ced.risi_p <> 0.0
			 AND d.sql_date >= '2015-04-01'
			 AND NOT EXISTS (SELECT 1 FROM #coinsurance_reserves AS Coins WHERE Coins.claim = cl3.claim AND Coins.rico = ced.rico)--Exclude Co Insurance claims
			) f
				GROUP BY f.claim
             )

			SELECT  
					@PRE_CededPaidClaim_HK =SUM(p.c_payment),
					@PRE_CededReserve_HK =SUM(ISNULL(r.c_reserves,0)- ISNULL(p.r_payment,0))
			FROM    #CLMENTRY c
					LEFT JOIN payments p ON p.claim = c.claim
					LEFT JOIN reserves r ON r.claim = c.claim;
	

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults SET src_value = @PRE_Premium_HK			WHERE measure_name = 'PREMIUM Premium Hong Kong';
        UPDATE  #MeasureResults SET src_value = @PRE_Commission_HK		WHERE measure_name = 'PREMIUM Commission Hong Kong';
        UPDATE  #MeasureResults	SET src_value = @PRE_Brokerage_HK		WHERE measure_name = 'PREMIUM Brokerage Hong Kong';
		UPDATE  #MeasureResults SET src_value = @PRE_CededPremium_HK	WHERE measure_name = 'PREMIUM Ceded Premium Hong Kong';
        UPDATE  #MeasureResults SET src_value = @PRE_CededCommission_HK	WHERE measure_name = 'PREMIUM Ceded Commission Hong Kong';
        UPDATE  #MeasureResults SET src_value = @PRE_CededBrokerage_HK	WHERE measure_name = 'PREMIUM Ceded Brokerage Hong Kong';
		UPDATE  #MeasureResults	SET src_value = @PRE_GrossPaidClaim_HK	WHERE measure_name = 'PREMIUM Gross Loss ALAE Paid Hong Kong';
        UPDATE  #MeasureResults	SET	src_value = @PRE_GrossReserve_HK	WHERE measure_name = 'PREMIUM Gross Loss ALAE Reserves Hong Kong';
	    UPDATE  #MeasureResults SET src_value = @PRE_CededPaidClaim_HK	WHERE measure_name = 'PREMIUM Ceded Loss ALAE Paid Hong Kong';
        UPDATE  #MeasureResults SET src_value = @PRE_CededReserve_HK	WHERE measure_name = 'PREMIUM Ceded Loss ALAE Reserves Hong Kong';

	--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old and the new values inserted as part of the same task.
	BEGIN TRANSACTION; 
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error inserting audit values in EDW_Staging.dbo.audit_result.';
		
		--Mark any old results for these measures as expired
        UPDATE ar
           SET ar.is_current = 0
          FROM dbo.audit_result	AS ar
		  JOIN #MeasureResults	AS mr	ON ar.measure_key = mr.measure_key
         WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
        (
            measure_key,
            audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            is_current
        )
        SELECT DISTINCT
            measure_key,
            @vdt_process_start_datetime AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;
		
		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

		/*Update etl_controller:*/                   
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message2,
            @pn_max_processed_event_id	= @vn_max_event_id;

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;
            
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log 
			@process_name	= @vs_process_name,
            @object_name	= @vs_object_name, 
			@user_message	= @vs_user_message,
            @status			= 0, 
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
    END CATCH;
