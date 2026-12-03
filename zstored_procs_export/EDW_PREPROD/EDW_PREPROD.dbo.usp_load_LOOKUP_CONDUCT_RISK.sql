-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_CONDUCT_RISK


--EXEC dbo.usp_load_LOOKUP_CONDUCT_RISK

CREATE PROCEDURE dbo.usp_load_LOOKUP_CONDUCT_RISK
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_CONDUCT_RISK
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_CONDUCT_RISK.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/09/2016	Kevin Broderick		Create lookup as requested by COT for reporting.
	**		06/30/2016	Kevin Broderick		Create HORIZON_REF as requested by COT for reporting.
	**		07/15/2016	Kevin Broderick		Create IsProfitCommissionDeferred  as requested by COT for reporting.
	**		07/22/2016	Kevin Broderick		Updated OB dateWritten join to be LEFT rather than INNER for polices w/o booking date
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
	
    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
	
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_CONDUCT_RISK;
        WITH    crf
                  AS ( SELECT   p.PolicyNumber ,
                                p.LeadFollowFlag ,
                                p.ConductRiskFlag
                       FROM     ( SELECT    p.sPolicyReference AS PolicyNumber ,
                                            CASE llo.LloydsLeader
                                              WHEN 'Y' THEN 'LEADER'
                                              WHEN 'N' THEN 'FOLLOWER'
                                            END AS LeadFollowFlag ,
                                            crf.sDescription AS ConductRiskFlag ,
                                            pa.nVersion ,
                                            RANK() OVER ( PARTITION BY p.sPolicyReference ORDER BY pa.nVersion DESC ) AS rnk
                                  FROM      AW_SRC.openbox_insight.Policy p
                                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo ON p.sPolicyReference = llo.PolicyNumber COLLATE DATABASE_DEFAULT
                                            LEFT JOIN AW_SRC.openbox_insight.PolicyActivity pa ON p.lPolicyKey = pa.lPolicyKey
                                            LEFT JOIN AW_SRC.openbox_insight.TypeOfConductRiskFlag crf ON pa.lTypeOfConductRiskFlagKey = crf.lTypeOfConductRiskFlagKey
                                  WHERE     crf.sDescription IS NOT NULL
                                ) p
                       WHERE    rnk = 1
                       UNION
                       SELECT  DISTINCT
                                mst.MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
                                CASE WHEN MYCO01 = '1' THEN 'LEADER'
                                     WHEN MYCO01 = '2' THEN 'FOLLOWER'
                                     ELSE ''
                                END AS LeadFollowFlag ,
                                CASE WHEN ext.MYCO02 = 'H' THEN 'HIGH'
                                     WHEN ext.MYCO02 = 'M' THEN 'MEDIUM'
                                     WHEN ext.MYCO02 = 'L' THEN 'LOW'
                                     ELSE ''
                                END AS ConductRiskFlag
                       FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                                INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail Company ON mst.MAPNSN = Company.NCNACD
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd ON sec.SKMANU = secd.SFMANU
                                                              AND sec.SKMASE = secd.SFMASE
                                                              AND sec.SKRKRS = secd.SFRKRS
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov ON secd.SFMANU = cov.COMANU
                                                              AND secd.SFMASE = cov.COMASE
                                                              AND secd.SFRKRS = cov.CORKRS
                                                              AND secd.SFSDSQ = cov.COSDSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                       WHERE    cov.COCTCO = 'AFLD'
                                AND MYEDDC = 'AFLDE1'
                                AND LTRIM(RTRIM(ext.MYCO01 + ext.MYCO02)) <> ''
                     )
            INSERT  INTO dbo.LOOKUP_CONDUCT_RISK
                    ( PolicyNumber ,
                      LeadFollowFlag ,
                      ConductRiskFlag
                    )
                    SELECT  PolicyNumber ,
                            LeadFollowFlag ,
                            ConductRiskFlag
                    FROM    crf;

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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

