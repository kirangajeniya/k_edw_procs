-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_additional_sectiondetail_fields_HK


CREATE PROCEDURE FGEN.usp_load_additional_sectiondetail_fields_HK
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

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN HONG KONG';
        
        DELETE  EDW_Staging.FGEN.additional_sectiondetail_fields
        WHERE   source_key = @source_key; 

              INSERT  INTO FGEN.additional_sectiondetail_fields
                ( POLICYCODE ,
                  SECTIONCODE ,
                  SECTIONDETAILCODE ,
                  TRAVEL_PLANTYPE ,
                  TRAVEL_REGION ,
                  TRAVEL_TYPE_CD ,
                  TRAVEL_CTRY_CD ,
                  TRAVEL_INS_DEFINITION ,
                  TRAVEL_INS_ELG ,
                  TRAVEL_TRVLR_SAME_AS_INSR ,
                  TRAVELLER_DETAILS_AVAIL ,
                  TRAVEL_PRIVILEDGE_APPLY ,
                  TRAVEL_MAXDAYSPERTRIP ,
				  excess,
                  SOURCE_KEY
		        )
                SELECT  pm.IUWP1_POL_NO AS POLICYCODE ,
                        pm.IUWP1_POL_NO + '_' + sd.IUWP2_SECT_CL AS SECTIONCODE ,
                        pm.IUWP1_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_'
                        + sd.IUWP2_SECT_NO AS SECTIONCODE ,
                        tplan.IAXMC_CD_DC AS TRAVEL_PLANTYPE ,
                        terr.IAXMC_CD_DC AS TRAVEL_REGION ,
                        famt.IAXMC_CD_DC AS TRAVEL_TYPE_CD ,
                        sdt.IUWP2_TR_TRVL_CTRY_CD AS TRAVEL_CTRY_CD ,
                        CAST(sdt.IUWP2_TR_INS_DEFN_DTL AS VARCHAR(200)) AS TRAVEL_INS_DEFINITION ,
                        CAST(sdt.IUWP2_TR_INS_ELG AS VARCHAR(200)) AS TRAVEL_INS_ELG ,
                        sdt.IUWP2_TR_INS_TRVL_FLG AS TRAVEL_TRVLR_SAME_AS_INSR ,
                        sdt.IUWP2_TR_DTL_AVAIL_FLG AS TRAVELLER_DETAILS_AVAIL ,
                        sdt.IUWP2_TR_PRIVLG_APPLY_FLG AS TRAVEL_PRIVILEDGE_APPLY ,
                        CAST(sdt.IUWP2_TR_AVG_DURN_PER_TRIP AS VARCHAR(10)) AS TRAVEL_MAXDAYSPERTRIP ,
						ded.IAXMC_CD_DC AS excess,
                        @source_key AS SOURCE_KEY
                FROM    AW_SRC.FGEN_HK.IUMPL2I sd
                        INNER JOIN AW_SRC.FGEN_HK.IUMPL2H sd_m ON sd_m.IUWP2_POL_NO = sd.IUWP2_POL_NO
                                                              AND sd_m.IUWP2_LAST_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
                                                              AND sd_m.IUWP2_ITEM_NO = sd.IUWP2_ITEM_NO
                                                              AND sd_m.IUWP2_SECT_NO = sd.IUWP2_SECT_NO
                        LEFT JOIN AW_SRC.FGEN_HK.IUMPL2T sdt ON sdt.IUWP2_POL_NO = sd.IUWP2_POL_NO
                                                              AND sdt.IUWP2_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
                                                              AND sdt.IUWP2_ITEM_NO = sd.IUWP2_ITEM_NO
                                                              AND sdt.IUWP2_SECT_NO = sd.IUWP2_SECT_NO
                        LEFT JOIN AW_SRC.FGEN_HK.IAXMMCCD tplan ON tplan.IAXMC_TP = 'COVR'
                                                              AND tplan.IAXMC_CD = sd.IUWP2_COVER_CD
                        LEFT JOIN AW_SRC.FGEN_HK.IAXMMCCD terr ON terr.IAXMC_TP = 'TERR'
                                                              AND terr.IAXMC_CD = sd.IUWP2_TERR_CD
                        LEFT JOIN AW_SRC.FGEN_HK.IAXMMCCD famt ON famt.IAXMC_TP = 'FAMT'
                                                              AND famt.IAXMC_CD = sdt.IUWP2_TR_TRVL_TYPE_CD
                        LEFT JOIN AW_SRC.FGEN_HK.IUMPL1A pm ON pm.IUWP1_POL_NO = sd.IUWP2_POL_NO
                                                              AND pm.IUWP1_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
						LEFT OUTER JOIN AW_SRC.FGEN_HK.IAXMMCCD AS ded ON ded.IAXMC_CD = sd.IUWP2_DED_CODE AND ded.IAXMC_TP = 'DED';
				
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
