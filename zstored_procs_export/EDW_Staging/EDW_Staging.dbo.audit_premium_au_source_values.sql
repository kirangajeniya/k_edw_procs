-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_premium_au_source_values



CREATE PROCEDURE [dbo].[audit_premium_au_source_values]
AS /*****************************************************************************
	**	Desc:	Writes only the premium AU audit values to  edw_staging.dbo.audit_results.
	**
	**
	**	Date:	     	Author:			       Description:
	**	----------	------------	     ---------------------------------------
    **	  14/02/2024  Colin Daley		Initial development.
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
        	  
	-- Declare all Audit measure variables for Premium AU
    DECLARE @PRE_Premium_AU			MONEY = 0;
    DECLARE @PRE_Commission_AU		MONEY = 0;	
    DECLARE @PRE_Brokerage_AU		MONEY = 0;
	
    DECLARE @PRE_CededPremium_AU	MONEY = 0;
    DECLARE @PRE_CededCommission_AU	MONEY = 0;	
    DECLARE @PRE_CededBrokerage_AU	MONEY = 0;

	DECLARE @PRE_GrossPaidClaim_AU	MONEY = 0;
    DECLARE @PRE_GrossReserve_AU	MONEY = 0;
	
    DECLARE @PRE_CededPaidClaim_AU	MONEY = 0;
    DECLARE @PRE_CededReserve_AU	MONEY = 0;

	--Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
    DROP TABLE #MeasureResults;  
    
    CREATE TABLE #MeasureResults
        (
          measure_key	 INT NOT NULL ,
          measure_name	 NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          edw_value		 MONEY NULL ,
          src_value		 MONEY NULL ,
          diff_between_edw_and_src MONEY NULL
        );
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    -- test this for duplicate measures
        INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0 AS edw_value ,
                        0 AS src_value ,
                        0 AS diff_between_edw_and_src
                FROM    dbo.audit_measure am
                        LEFT JOIN dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
                                                              AND akv.is_active = am.is_active
                WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 
												'PREMIUM Premium Australia',
                                                'PREMIUM Brokerage Australia',
                                                'PREMIUM Commission Australia',
                                                'PREMIUM Ceded Premium Australia',
                                                'PREMIUM Ceded Brokerage Australia',
                                                'PREMIUM Ceded Commission Australia',
												'PREMIUM Gross Loss ALAE Paid Australia',
												'PREMIUM Gross Loss ALAE Reserves Australia',
												'PREMIUM Ceded Loss ALAE Paid Australia',
												'PREMIUM Ceded Loss ALAE Reserves Australia'
												);
    
	    --Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';

		/*---------------------------------Source Audits - Premium SG---------------------------------*/
		IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#clmentry') )
		DROP TABLE #clmentry;

		SELECT  DISTINCT
				c.claim ,
				c.policy ,
				c.rencnt
		INTO	#clmentry
		FROM    AW_SRC.premium_Australia.clm100 c
				INNER JOIN AW_SRC.premium_Australia.uwm100 p  ON p.policy = c.policy AND p.rencnt = c.rencnt AND p.endcnt = c.endcnt
				LEFT  JOIN AW_SRC.premium_Australia.clm130 gp ON c.claim = gp.claim
				LEFT  JOIN AW_SRC.premium_Australia.clm131 gr ON c.claim = gr.claim
				LEFT  JOIN AW_SRC.premium_Australia.clm301 cp ON c.claim = cp.claim
		--WHERE   ISNULL(p.deleted_flag,0) != 1

		IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#pa_data') )
		DROP TABLE #pa_data;

		SELECT DISTINCT a.policy,a.rencnt 
			INTO #pa_data 
			FROM (SELECT policy,rencnt,p.comdat,p.expdat,p.polsta,p.trndat,p.endcnt,
						 RANK() OVER (PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC) AS is_current 
					FROM AW_SRC.premium_Australia.uwm100 AS p
				) a
			WHERE a.is_current =1 ;

		CREATE INDEX temp ON #pa_data(policy,rencnt);

		--SG gross uw amounts
		SELECT  
				@PRE_Premium_AU		=SUM(CASE WHEN p.dir_ri = 1 THEN r.prem_r + r.com2_r ELSE r.prem_r END) ,
				@PRE_Commission_AU	=SUM(CASE WHEN p.dir_ri = 1 THEN r.com3_r + com4_r	 ELSE r.com2_r+r.com3_r+com4_r END) ,
				@PRE_Brokerage_AU	=SUM(r.com1_r) 
		FROM    AW_SRC.premium_Australia.uwm100				AS p
				INNER JOIN #pa_data							AS pa	ON pa.policy = p.policy AND pa.rencnt = p.rencnt
				LEFT JOIN AW_SRC.premium_Australia.uwm120	AS r	ON r.policy = p.policy AND r.rencnt = p.rencnt AND r.endcnt = p.endcnt 
		WHERE	1=1 
				--AND p.branch ='SB'
				--AND ISNULL(p.deleted_flag,0) != 1
				--AND ISNULL(r.deleted_flag,0) != 1
				AND p.releas = 1				
				AND p.entdat >= '2024-03-16' -- for UAT testing

			
		--AU ceded uw amounts
		SELECT  @PRE_CededPremium_AU	=SUM(ROUND(r.ripr * CASE WHEN ty.treaty IS NULL THEN 1 ELSE ISNULL(tm.ParticipantShareOfWhole,1) END,2) ),
				@PRE_CededCommission_AU	=SUM(ROUND((r.ric1 + r.ric2) * CASE WHEN ty.treaty IS NULL THEN 1 ELSE ISNULL(tm.ParticipantShareOfWhole,1) END,2) ),
				@PRE_CededBrokerage_AU	=0.00
		FROM    AW_SRC.premium_Australia.uwm200				AS c
				INNER JOIN AW_SRC.premium_Australia.uwm100	AS p	ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt
				INNER JOIN #pa_data							AS pa	ON pa.policy=p.policy  AND pa.rencnt=p.rencnt
				LEFT JOIN AW_SRC.premium_Australia.uwd200	AS r	ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND c.csftq = r.csftq AND c.rico = r.rico
				LEFT JOIN AW_SRC.premium_Australia.xmm025	AS ty	ON ty.treaty = r.rico
				LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic	AS tm ON tm.TreatyCode = ty.treaty AND tm.source_key=18
		WHERE	1=1 
				--AND p.branch ='SB'
				--AND ISNULL(p.deleted_flag,0) != 1
				--AND ISNULL(c.deleted_flag,0) != 1   
				--AND ISNULL(r.deleted_flag,0) != 1
				AND ISNULL(p.releas,0) = 1
				--AND r.rico != 'RPQS10' -- required for AU?
			
		--AU gross claims amounts
		;WITH    
		payments
			AS ( SELECT p.claim ,
						SUM(p.net_d)	AS c_payment,
						SUM(p.netr_d)	AS r_payment
				   FROM AW_SRC.premium_Australia.Clm130	AS p
				  INNER JOIN #CLMENTRY	AS c ON p.claim = c.claim
				  WHERE p.releas = 1
				GROUP BY p.claim
				),
		reserves
			AS ( SELECT p.claim ,
						SUM(p.res_r)	AS c_reserves
				   FROM AW_SRC.premium_Australia.Clm131	AS p
				  INNER JOIN #CLMENTRY	AS c ON p.claim = c.claim
			   GROUP BY p.claim
				)
		SELECT 
				@PRE_GrossPaidClaim_AU	=SUM(ISNULL(payments.c_payment,0)) ,
				@PRE_GrossReserve_AU	=SUM(ISNULL(reserves.c_reserves,0) - ISNULL(payments.r_payment,0))
		FROM    #CLMENTRY C
				LEFT JOIN payments ON payments.claim = C.claim COLLATE DATABASE_DEFAULT
				LEFT JOIN reserves ON reserves.claim = C.claim COLLATE DATABASE_DEFAULT
		
		IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id=OBJECT_ID('TEMPDB.DBO.#ceded_reserves'))
		DROP TABLE #ceded_reserves;

		CREATE TABLE #ceded_reserves
		(
			claim			VARCHAR(24) NULL,
			csftq			VARCHAR(2) NULL,
			rico			VARCHAR(14) NULL,
			risi_p			NUMERIC(10,6) NULL,
			vcount			INT NULL,
			risi_p_change	NUMERIC(21,6) NULL,
			entdat			DATETIME NULL,
			is_latest		INT NULL,
			w_risi_p		NUMERIC(10,6) NULL
		);

		INSERT INTO #ceded_reserves (claim,csftq,rico,risi_p,vcount,risi_p_change,entdat,is_latest,w_risi_p)
		SELECT cr.claim,
				cr.csftq,
				cr.rico,
				cr.risi_p/100 AS risi_p,
				cr.vcount,
				0 AS risi_p_change,
				cr.entdat,
				RANK() OVER (PARTITION BY cr.claim,cr.csftq,cr.rico ORDER BY cr.vcount DESC) AS is_latest, --to consider latest vcount
				0 AS w_risi_p
		   FROM AW_SRC.premium_Australia.Clm300	AS cr
		  INNER JOIN #CLMENTRY	AS c ON c.claim = cr.claim

		UPDATE c
		   SET risi_p_change = (CASE WHEN c.vcount = 0 THEN c.risi_p ELSE c.risi_p - prv.risi_p END)
		  FROM #ceded_reserves		AS c
		  LEFT JOIN #ceded_reserves	AS prv ON prv.claim = c.claim AND prv.rico = c.rico AND prv.vcount = c.vcount-1
	
		--update total ri% for non W txns
		;WITH 
		tot_risi_p AS 
		(SELECT cr.claim, SUM(cr.risi_p_change) AS tot_risi_p  	 
			FROM #ceded_reserves cr 	 
			WHERE csftq != 'W'
		GROUP BY cr.claim	)
		UPDATE cr
			SET cr.w_risi_p = ISNULL(t.tot_risi_p,0)
			FROM #ceded_reserves cr
			LEFT JOIN tot_risi_p t ON t.claim = cr.claim
			WHERE cr.csftq = 'W';

		;WITH 
		  payments AS 
			 (SELECT p.claim,
					 SUM(p.ramt * -1) AS c_payment,
					 SUM(p.ramtr * -1) AS r_payment
				FROM AW_SRC.premium_Australia.clm301 p
			   INNER JOIN #clmentry c ON p.claim = c.claim
			GROUP BY p.claim
		    ),
		  reserves AS 
			  (SELECT gross.claim,
					  SUM(-1 * (1 - ced.w_risi_p) * ced.risi_p_change * gross.res_r) AS c_reserves
				FROM AW_SRC.premium_Australia.Clm131 gross
			   INNER JOIN #ceded_reserves ced ON gross.claim = ced.claim
			   WHERE gross.res_r != 0.00
			GROUP BY gross.claim
			  )
		SELECT @PRE_CededPaidClaim_AU	= SUM(p.c_payment),
			   @PRE_CededReserve_AU		= SUM(ISNULL(r.c_reserves, 0) - ISNULL(p.r_payment,0))
		FROM #clmentry c
		FULL OUTER JOIN payments AS p	ON p.claim = c.claim
		FULL OUTER JOIN reserves AS r	ON r.claim = c.claim;

        -----------EDW-5700 & EDW-4727 Add XOL into audits 
        SELECT @PRE_CededReserve_AU = @PRE_CededReserve_AU+SUM(ISNULL(a.x_reserves,0))
		FROM
			(SELECT xol.claim,
				    SUM(-1*t.ParticipantShareOfWhole *xol.xolto_r) AS x_reserves
			   FROM AW_SRC.premium_Australia.Clm101			AS xol
			  INNER JOIN AW_SRC.premium_Australia.clm100	AS c	ON c.claim = xol.claim
			  INNER JOIN AW_SRC.premium_Australia.clm110	AS c110	ON  c.claim = c110.claim AND c110.clmant = 1
			  INNER JOIN DM_DataStandard.premium.TreatyParticipantMapStatic	AS t ON  t.TreatyCode = xol.xolno AND t.source_key = 18 AND t.is_xol = 1
			  WHERE 1=1
					--CAST(ISNULL(xol.trndat,xol.entdat) AS DATE) >= '2015-04-01'
					--AND c.branch = 'SB'
					AND (xol.xolto_r != 0.00 OR xol.xolto != 0.00)
		   GROUP BY xol.claim
		   ) AS a;

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
		-- AU
        UPDATE  #MeasureResults SET src_value = @PRE_Premium_AU			WHERE   measure_name = 'PREMIUM Premium Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_Commission_AU		WHERE   measure_name = 'PREMIUM Commission Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_Brokerage_AU		WHERE   measure_name = 'PREMIUM Brokerage Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_CededPremium_AU	WHERE   measure_name = 'PREMIUM Ceded Premium Australia';
        UPDATE  #MeasureResults	SET src_value = @PRE_CededCommission_AU	WHERE   measure_name = 'PREMIUM Ceded Commission Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_CededBrokerage_AU  WHERE   measure_name = 'PREMIUM Ceded Brokerage Australia';
		UPDATE  #MeasureResults SET src_value = @PRE_GrossPaidClaim_AU	WHERE   measure_name = 'PREMIUM Gross Loss ALAE Paid Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_GrossReserve_AU	WHERE   measure_name = 'PREMIUM Gross Loss ALAE Reserves Australia';
	    UPDATE  #MeasureResults SET src_value = @PRE_CededPaidClaim_AU	WHERE   measure_name = 'PREMIUM Ceded Loss ALAE Paid Australia';
        UPDATE  #MeasureResults SET src_value = @PRE_CededReserve_AU	WHERE   measure_name = 'PREMIUM Ceded Loss ALAE Reserves Australia';
 
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		--and the new values inserted as part of the same task.
        BEGIN TRANSACTION; 
         -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
		
        UPDATE  ar
        SET     ar.is_current = 0
        FROM    dbo.audit_result	 AS ar
                JOIN #MeasureResults AS mr ON ar.measure_key = mr.measure_key
        WHERE   ar.is_current = 1;

        INSERT  INTO dbo.audit_result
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
                        @vdt_process_start_datetime	AS audit_datetime ,
                        edw_value ,
                        src_value ,
                        known_variance ,
                        diff_between_edw_and_src ,
                        1	AS is_current
                FROM    #MeasureResults;
				

      /*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

      /*Update etl_controller:*/                   
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime	= @vdt_process_start_datetime,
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
