-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_revised_claimsdata_premium_LB


CREATE PROCEDURE dbo.usp_load_revised_claimsdata_premium_LB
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
	 
	 DECLARE @vn_rows_processed_temp BIGINT;
     SET @vn_rows_processed_temp = 0;

    BEGIN TRY 

        BEGIN TRANSACTION; 

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM LABUAN'
        
		/******SD-39833: To Fix cases where loss got updated/deleted from clm120*********/
		IF OBJECT_ID('tempdb..#claim_section_list') IS NOT NULL
	 	DROP TABLE #claim_section_list

		SELECT LTRIM(RTRIM(claim)) AS claim,
			  LTRIM(RTRIM(clmant)) AS clmant,
			  ISNULL(NULLIF(LTRIM(RTRIM(loss)),''),'X') AS loss,
			  ISNULL(NULLIF(LTRIM(RTRIM(loss2)),''),'X') AS loss2,
			  clitem,
			  CAST('dummy' AS VARCHAR(50)) AS claim_code,
			  CAST('dummy' AS VARCHAR(50)) AS claim_section			  
		INTO    #claim_section_list
		FROM    AW_SRC.premium_labuan.clm120 ;


		
		UPDATE    #claim_section_list
		SET claim_code = claim + '-' + CAST(clmant AS VARCHAR(3)) + '-' + loss + '-' + loss2,
		claim_section = claim + '-' + CAST(clmant AS VARCHAR(3)) + '-' + loss + '-' + loss2 + '-' + CAST(clitem AS VARCHAR(3));



		IF OBJECT_ID('tempdb..#MissingclaimstoInsert') IS NOT NULL
			DROP TABLE #MissingclaimstoInsert

		SELECT   mc.CLM_SECT_CD,mc.CLM_CD,mc.CLM_MSTR_REF,clm.claim_section,clm.claim
		INTO #MissingclaimstoInsert
		 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rc (NOLOCK)
				INNER JOIN  EDW_PREPROD.dbo.MAP_CLM_EDW mc ON mc.BE_ID = rc.CLM_SECT_OID
				LEFT JOIN #claim_section_list csl ON csl.claim_section = mc.CLM_SECT_CD COLLATE DATABASE_DEFAULT
				LEFT JOIN #claim_section_list clm ON clm.claim = mc.CLM_MSTR_REF COLLATE DATABASE_DEFAULT
		WHERE    rc.source_key = @source_key
				AND rc.RI_ATTACHMENT_SEQUENCE_OI = '508699'
				AND mc.CLAIM_SOURCE = 'PREMIUM'
				AND csl.claim_section IS NULL
				AND mc.END_DATE = '9999-12-31 00:00:00.000'
                
       
	   	INSERT  INTO EDW_Staging..[STG_CLM_CBE_Claim_premium] 
		SELECT DISTINCT msi.CLM_CD,
						CLM_NAME ,
						CLM_MST_REF ,
                        MSTR_PLCY_CD ,
                        CLM_TYPE_CD ,
                        CLM_STAT_CD ,
                        LOSS_BRKR_REF1 ,
                        LOSS_BRKR_REF2 ,
                        DT_LOSS_FROM ,
                        DT_LOSS_TO ,
                        EVNT_DT ,
                        ADVSD_DT ,
                        ATTACH_DT ,
                        DT_LAST_MVMT ,
                        DT_LAST_SEEN ,
                        NEXT_REV_DT ,
                        DT_LAST_UPDT ,
                        CLM_CLSD_DT ,
                        DT_LOSS_QUAL_CD ,
					    LVL1_CAT_CD ,
                        LVL2_CAT_CD ,
                        LVL3_CAT_CD ,
                        HNDL_BRANCH_CD ,
                        ORGN_BRANCH_CD ,
                        SBRGTN_CD ,
                        DNL_REASON_CD ,
                        ACTN_CD ,
                        CLM_HNDLR_CD ,
                        EMP_CLM_HNDLR_CD ,
                        INTGRTD_OCC_CD ,
                        NRTV_GRP_CD ,
                        CLMT_CD ,
                        LOSS_BRKR_CD ,
                        ASSRD_CD ,
                        USR_LAST_UPDT_CD ,
                        LOSS_AREA_CD ,
                        LOSS_CAUSE_CD ,
                        LOSS_ANLYS2_CD ,
                        LOSS_ANLYS3_CD ,
                        LOSS_ANLYS4_CD ,
                        ADVICE_TYPE_QUALIFIER ,
                        DIARY_DUE_DT ,
                        DIARY_FREQ ,
                        DIARY_EMPLOYEE_NM ,
                        @source_key
		FROM   #MissingclaimstoInsert AS msi
		INNER JOIN EDW_Staging..[STG_CLM_CBE_Claim_premium] AS [scccp] 
					ON  msi.claim = scccp.CLM_MST_REF
		WHERE scccp.source_key = @source_key
		AND NOT EXISTS (SELECT 1 FROM EDW_Staging..[STG_CLM_CBE_Claim_premium] AS [scccp2] 
								 WHERE [scccp2].CLM_CD = msi.CLM_CD COLLATE DATABASE_DEFAULT
								 AND scccp2.source_key = scccp.source_key
						)
		
		;
		
		SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();      

			INSERT  INTO EDW_Staging..STG_CLM_CBE_ClaimsSection_premium					
			SELECT DISTINCT msi.CLM_CD AS CLM_CD ,
				msi.CLM_SECT_CD AS SECT_CD ,
                'Layer' AS SECT_NAME ,
                '-9999' AS UALN_TYP ,
                '0' AS PART_GRP_NUM ,
                '-9999' AS MJR_PART_TYP_CD ,
                '-9999' AS MJR_PART_TYP ,
                '0' AS MVMT1_TYP1_LST_MVD_CD ,
                '0' AS MVMT2_TYP1_LST_MVD_CD ,
                '0' AS MVMT3_TYP1_LST_MVD_CD ,
                '-9999' AS AUTH_BY_CD,
				@source_key
           FROM    #MissingclaimstoInsert AS msi
		   WHERE NOT EXISTS (SELECT 1 FROM EDW_Staging..STG_CLM_CBE_ClaimsSection_premium AS cs
								 WHERE cs.SECT_CD = msi.CLM_SECT_CD COLLATE DATABASE_DEFAULT
								 AND cs.source_key = @source_key);

		 SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();      
				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = @vn_rows_processed_temp;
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


