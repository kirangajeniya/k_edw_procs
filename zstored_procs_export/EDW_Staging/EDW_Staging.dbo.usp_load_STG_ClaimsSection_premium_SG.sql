-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_ClaimsSection_premium_SG

/*****************************************************************************************************************************
**		Name:	dbo.usp_load_STG_ClaimsSection_premium_SG
----------------------------------------------------------------------------
--Change details
----------------
**		Date:			Author:			Description:
**		----------		------------	---------------------------------------
		2020-July-20	Kanagavel A     Commented out open and reopen code for allowing latest claim status change
******************************************************************************************************************************/


CREATE PROCEDURE  [dbo].[usp_load_STG_ClaimsSection_premium_SG]
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE';

		DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';
        
		DELETE EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_premium WHERE source_key = @source_key 

		--Stage only post acquisition Claims--
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.##pa_claims') )
            DROP TABLE #pa_claims;

            SELECT  DISTINCT
                    c.claim ,
                    c.policy ,
                    c.rencnt
			INTO	#pa_claims
            FROM    AW_SRC.premium_singapore.clm100 c
            WHERE    
                    (CAST(c.entdat AS DATE) >= '2015-04-01' AND c.entdat >= DATEADD(day,-@days_tostage, GETDATE()) )
                    OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp where c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr where c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm301 cp where c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm300 cr where c.claim = cr.claim AND CAST(cr.entdat AS DATE) >= '2015-04-01' AND CAST(cr.entdat AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					
		CREATE INDEX TEMP ON #pa_claims (claim); 

		/************Stage Open and Reopened Claims(older ones too)************/
		;WITH open_claims AS 
		(
			SELECT	cs.claim, cs.clstat, cs.is_latest
			FROM 
					(
					SELECT	c.claim,
							c.clstat,
							RANK() OVER (PARTITION BY c.claim ORDER BY c.entdat DESC, c.enttim DESC	) AS is_latest
					FROM	AW_SRC.premium_singapore.Clm102 c
							INNER JOIN AW_SRC.premium_singapore.clm100 c2 ON c2.claim = c.claim
					WHERE	c2.branch = 'SB'
							AND c2.polonf = 'Y' --Premium System Claim
							AND (c.entdat >= DATEADD(day,-@days_tostage, GETDATE())
								OR
								c2.revdat >= DATEADD(day,-@days_tostage, GETDATE())
								)
					) cs
			WHERE	cs.is_latest=1
					--AND cs.clstat IN ('O','R')
		)

		INSERT INTO #pa_claims(claim, policy, rencnt)
		SELECT  DISTINCT  
				c.claim ,
				c.policy ,  
                c.rencnt 
		FROM    AW_SRC.premium_singapore.clm100 c  
				INNER JOIN open_claims oc ON oc.claim = c.claim
		WHERE	
				NOT EXISTS (SELECT 1 FROM #pa_claims pa WHERE pa.claim = c.claim)


   IF EXISTS ( SELECT    *
              FROM      tempdb.dbo.sysobjects
              WHERE     id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY') )
    DROP TABLE #CLMENTRY;

  SELECT    claim ,
            clstat ,
            entdat ,
            entid ,
            enttim ,
            stcaus ,
            stdat
  INTO      #CLMENTRY
  FROM      ( SELECT    cs.claim ,
                        clstat ,
                        entdat ,
                        entid ,
                        enttim ,
                        stcaus ,
                        stdat ,
                        CAST(CONVERT(VARCHAR(10), stdat, 120) + ' '
                        + CAST(enttim AS VARCHAR(20)) AS DATETIME) AS timedate ,
                        RANK() OVER ( PARTITION BY cs.claim ORDER BY CAST(CONVERT(VARCHAR(10), stdat, 120)
                                      + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) DESC ) AS RNK
              FROM      AW_SRC.premium_singapore.Clm102 cs
						INNER JOIN #pa_claims pa ON pa.claim = cs.claim
            ) A
  WHERE     A.RNK = 1;

                INSERT  INTO EDW_Staging..[STG_CLM_CBE_ClaimsSection_premium]
                        SELECT DISTINCT
                                CASE WHEN cl.loss = ' '
                                     THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-' + 'X' + '-' + 'X'
                                     WHEN cl.loss2 = ' '
                                     THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                          + '-' + 'X'
                                     ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                END AS CLM_CD ,
                                CASE WHEN cl.loss = ' '
                                     THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-' + 'X' + '-' + 'X' + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clitem)))
                                     WHEN cl.loss2 = ' '
                                     THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                          + '-' + 'X' + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clitem)))
                                     ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                          + '-'
                                          + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clitem)))
                                END AS SECT_CD ,
                                'Layer' AS SECT_NAME ,
                                '-9999' AS UALN_TYP ,
                                '0' AS PART_GRP_NUM ,
                                '-9999' AS MJR_PART_TYP_CD ,
                                '-9999' AS MJR_PART_TYP ,
                                '0' AS MVMT1_TYP1_LST_MVD_CD ,
                                '0' AS MVMT2_TYP1_LST_MVD_CD ,
                                '0' AS MVMT3_TYP1_LST_MVD_CD ,
                                '-9999' AS AUTH_BY_CD ,
                                @source_key
                        FROM    AW_SRC.premium_singapore.clm100 c
								INNER JOIN #pa_claims pa ON pa.claim = c.claim
                                INNER JOIN AW_SRC.premium_singapore.Clm120 cl ON c.claim = cl.claim
                                LEFT JOIN #CLMENTRY ce ON c.claim = ce.claim 
								--LEFT JOIN AW_SRC.premium_singapore.clm140 cl4 ON c.claim = cl4.claim
								--LEFT JOIN AW_SRC.premium_singapore.Clm101 cl1 ON c.claim = cl1.claim
                        WHERE   c.branch = 'SB' 
								--AND (c.entdat >= '2015-04-01' or cr.trndat >= '2015-04-01' OR cl3.trndat >='2015-04-01' OR ce.clstat IN  ('O', 'R') OR 
								--cl4.set_date >= '2015-04-01' OR cl1.trndat >= '2015-04-01' );

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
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
