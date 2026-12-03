-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_claim


CREATE PROCEDURE premium_hk.usp_load_claim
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

	
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
	
	
	
        IF EXISTS ( SELECT  1
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY') )
            DROP TABLE #CLMENTRY;

        SELECT  claim ,
                clstat ,
                entdat ,
                entid ,
                enttim ,
                stcaus ,
                stdat
        INTO    #CLMENTRY
        FROM    ( 	SELECT	   cs.claim ,
                               clstat ,
                               entdat ,
                               entid ,
                               enttim ,
                               stcaus ,
                               stdat ,							   	
								CASE WHEN LEN(enttim) != 8 THEN CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST('00:00:00' AS VARCHAR(20)) AS DATETIME)
									 ELSE CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) 
								END AS timedate,
								RANK() OVER ( PARTITION BY cs.claim 
											  ORDER BY 
											  CASE WHEN LEN(enttim) != 8 THEN CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST('00:00:00' AS VARCHAR(20)) AS DATETIME)
									               ELSE CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) 
								             END
											 DESC) AS RNK
                        FROM   AW_SRC.premium_hongkong.clm102_delta AS cs
							   WHERE EXISTS( SELECT 1 FROM  AW_SRC.premium_hongkong.clm100_delta AS c  
											INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp 
											ON c.policy = pp.policy 
											AND c.rencnt = pp.rencnt
											WHERE c.claim = cs.claim 
											AND c.archived = 0)
								AND cs.archived = 0
				  
                ) A
        WHERE   A.RNK = 1;


    	TRUNCATE TABLE EDW_Staging.premium_hk.claim;



        BEGIN TRANSACTION; 
			
        INSERT  INTO EDW_Staging.premium_hk.claim (CLM_CD,
                           CLM_NAME,
                           CLM_MST_REF,
                           MSTR_PLCY_CD,
                           CLM_TYPE_CD,
                           CLM_STAT_CD,
                           LOSS_BRKR_REF1,
                           LOSS_BRKR_REF2,
                           DT_LOSS_FROM,
                           DT_LOSS_TO,
                           EVNT_DT,
                           ADVSD_DT,
                           ATTACH_DT,
                           DT_LAST_MVMT,
                           DT_LAST_SEEN,
                           NEXT_REV_DT,
                           DT_LAST_UPDT,
                           CLM_CLSD_DT,
                           DT_LOSS_QUAL_CD,
                           LVL1_CAT_CD,
                           LVL2_CAT_CD,
                           LVL3_CAT_CD,
                           HNDL_BRANCH_CD,
                           ORGN_BRANCH_CD,
                           SBRGTN_CD,
                           DNL_REASON_CD,
                           ACTN_CD,
                           CLM_HNDLR_CD,
                           EMP_CLM_HNDLR_CD,
                           INTGRTD_OCC_CD,
                           NRTV_GRP_CD,
                           CLMT_CD,
                           LOSS_BRKR_CD,
                           ASSRD_CD,
                           USR_LAST_UPDT_CD,
                           LOSS_AREA_CD,
                           LOSS_CAUSE_CD,
                           LOSS_ANLYS2_CD,
                           LOSS_ANLYS3_CD,
                           LOSS_ANLYS4_CD,
                           ADVICE_TYPE_QUALIFIER,
                           DIARY_DUE_DT,
                           DIARY_FREQ,
                           DIARY_EMPLOYEE_NM,
                           source_key)
            SELECT DISTINCT 
					CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2))),' '),'X')
								  AS CLM_CD ,
					 CASE WHEN ISNULL(c.loss1, '') + ISNULL(c.loss2, '') + ISNULL(c.loss3,'') = ' ' then '-9999'
						 ELSE  ISNULL(c.loss1, '') + ISNULL(c.loss2, '') + ISNULL(c.loss3,'') 
                        END AS CLM_NAME ,
                        LTRIM(RTRIM(c.claim)) AS CLM_MST_REF ,
                        c.policy + '_' + CAST(c.rencnt AS VARCHAR(2))+ '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS MSTR_PLCY_CD ,
                        '1' AS CLM_TYPE_CD ,
                        stmap.ClaimStatusCode AS CLM_STAT_CD ,
                        IIF(ISNULL(c.brkref,'')='','-9999',c.brkref) AS LOSS_BRKR_REF1 ,
                        '-9999 ' AS LOSS_BRKR_REF2 ,
						CONVERT (VARCHAR(40),COALESCE(c.losdat,c.entdat,'01/01/1900'), 101) AS DT_LOSS_FROM ,
                        CONVERT (VARCHAR(40),COALESCE(c.losdat,c.entdat,'01/01/1900'), 101) AS DT_LOSS_TO ,
                        CONVERT (VARCHAR(40),COALESCE(c.losdat,c.entdat,'01/01/1900'), 101)AS EVNT_DT ,
                        CONVERT (VARCHAR(40), c.notdat, 101) AS ADVSD_DT ,
                        CONVERT (VARCHAR(40), c.entdat, 101) AS ATTACH_DT ,
                        '01/01/1900' AS DT_LAST_MVMT ,
						CONVERT (VARCHAR(40), ISNULL(ce.stdat,'01/01/1900'), 101) AS DT_LAST_SEEN ,
						CONVERT (VARCHAR(40), ISNULL(c.nxtdat,'01/01/1900'), 101)AS NEXT_REV_DT ,
                        CONVERT (VARCHAR(40), ISNULL(ce.stdat,'01/01/1900'), 101) AS DT_LAST_UPDT ,
                        CASE WHEN ce.clstat = 'C'
                             THEN CONVERT(VARCHAR(40), ce.stdat, 101)
                             ELSE '01/01/1900'
                        END AS CLM_CLSD_DT ,
                        '-9999' AS DT_LOSS_QUAL_CD ,
						'-9999 ' AS LVL1_CAT_CD ,/*EDW_2146*/
                        CASE WHEN cat1.sval IS NOT NULL
                            THEN 'PHK'+cat1.sval
                            ELSE '-9999'
                        END  AS LVL2_CAT_CD ,
                        '-9999 ' AS LVL3_CAT_CD ,
                        'HNGKAST' AS HNDL_BRANCH_CD ,
                        '-9999' AS ORGN_BRANCH_CD ,
						CASE WHEN Sub_stat = 'R' THEN 'SUY'
							 WHEN Sub_stat = 'U' THEN 'SUU'
							 ELSE 'SUN'
						END AS SUBR_CD,
                        '-9999' AS DNL_REASON_CD ,
                        ISNULL('CS' + NULLIF(dbo.get_premium_stat_value(c.styp20,c.sval20,'C018'),''), '-9999') AS ACTN_CD ,
						CASE WHEN c.nxtid IS NOT NULL AND c.nxtid!= ''THEN 'PHK'+c.nxtid
							 ELSE '-9999'
							 END AS CLM_HNDLR_CD ,
						CASE WHEN ce.entid IS NOT NULL AND ce.entid!= ''THEN 'PHK'+ce.entid
							 ELSE '-9999'
							 END AS EMP_CLM_HNDLR_CD ,
                        '-9999' AS INTGRTD_OCC_CD ,
                        '-9999' AS NRTV_GRP_CD ,
                        'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))+ CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant))) AS CLMT_CD ,
                        'PHK' + c.agent AS LOSS_BRKR_CD ,
                        'PHK'+ pa.insref+ '_' + pa.name1 AS ASSRD_CD ,
                        CASE WHEN ce.entid IS NOT NULL AND ce.entid!= ''THEN 'PHK'+ce.entid
							 ELSE '-9999'
							 END AS USR_LAST_UPDT_CD ,
                        corig.CountryCode AS LOSS_AREA_CD ,
                        ISNULL('PHK'+loc.loss, '-9999') AS LOSS_CAUSE_CD ,
                        CASE WHEN ISNULL(cl.loss2,'') = ' ' THEN '-9999'
                             ELSE cl.loss2
                        END AS LOSS_ANLYS2_CD ,
                        '-9999' AS LOSS_ANLYS3_CD ,
                        '-9999' AS LOSS_ANLYS4_CD ,
                        '-9999 ' AS ADVICE_TYPE_QUALIFIER ,
						CONVERT (VARCHAR(40), ISNULL(c.nxtdat,'01/01/1900'), 101)AS DIARY_DUE_DT ,
                        '-9999' AS DIARY_FREQ ,
                        '-9999' AS DIARY_EMPLOYEE_NM ,
                        @source_key AS source_key
                FROM    AW_SRC.premium_hongkong.clm100_delta AS c
						INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS cl ON c.claim = cl.claim
						INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = c.policy AND pa.rencnt = c.rencnt--pa.claim = c.claim
						LEFT JOIN #clmentry ce ON c.claim = ce.claim 
						LEFT JOIN AW_SRC.premium_hongkong.clm140 cs ON c.claim = cs.claim AND Sub_stat IN ('R', 'U')
						LEFT JOIN  aw_src.premium_hongkong.xmm048 cat1 ON SUBSTRING(c.sval20,CHARINDEX(cat1.styp, c.styp20, 1), 4) = cat1.sval 
						                                                  AND cat1.styp = 'C002' AND  CHARINDEX(cat1.styp, c.styp20) >= 1 
																		  AND SUBSTRING(c.sval20, CHARINDEX('C002', c.styp20, 1), 4) <> '0001'
                        LEFT JOIN DM_DataStandard.[premium].[ClaimStatusMap] stmap ON ce.clstat = stmap.PremiumClaimStatusCode
                        LEFT JOIN DM_DataStandard.[premium].[CountryMap] corig ON c.cntry = corig.PremiumCountryCode 
						LEFT JOIN AW_SRC.premium_hongkong.xmm007 loc ON cl.loss = loc.loss 
						LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
          
                WHERE   c.archived = 0
				AND cl.archived = 0
				
                        ;	

     
        SET @vn_rows_processed = ROWCOUNT_BIG();

				
		/*Gather info for etl_controller*/
			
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
