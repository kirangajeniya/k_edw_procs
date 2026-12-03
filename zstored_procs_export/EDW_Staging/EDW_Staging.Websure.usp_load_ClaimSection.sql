-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_ClaimSection


--EXEC Websure.usp_load_ClaimSection
--SELECT * FROM Websure.ClaimSection

CREATE PROCEDURE Websure.usp_load_ClaimSection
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

		/*--set Source key --*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key 
		FROM insight.dbo.sources WITH (NOLOCK)
		WHERE source_name = 'Websure'
        
		/*delete table before load*/
		DELETE EDW_Staging.Websure.ClaimSection 
		WHERE source_key = @source_key 

				INSERT  INTO EDW_Staging.Websure.ClaimSection
				(
				     CLM_CD
					,SECT_CD
					,SECT_NAME
          ,MSTR_PLCY_CD
					,UALN_TYP
					,PART_GRP_NUM
					,MJR_PART_TYP_CD
					,MJR_PART_TYP
					,MVMT1_TYP1_LST_MVD_CD
					,MVMT2_TYP1_LST_MVD_CD
					,MVMT3_TYP1_LST_MVD_CD
					,AUTH_BY_CD
					,source_key
				)			

				 SELECT DISTINCT                     
						 ClmTran.ClaimCode AS CLM_CD						
            ,CAST(ClmTran.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ClmTran.InsuredID, '-9999') AS VARCHAR(20))
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999')
             AS SECT_CD
						,'Layer' AS SECT_NAME
            ,(LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(cl.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(cl.PolicyID AS VARCHAR(10))
               + '_' + ISNULL((SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) ), '0')
               + '_' + ISNULL((CAST(ISNULL(ClmTran.LocationCode, 99999) AS VARCHAR)), '99999')
               ) AS MSTR_PLCY_CD
						,'-9999' AS UALN_TYP
						,0 AS PART_GRP_NUM
						,'-9999' AS MJR_PART_TYP_CD
						,'-9999' AS MJR_PART_TYP
						,0 AS MVMT1_TYP1_LST_MVD_CD
						,0 AS MVMT2_TYP1_LST_MVD_CD
						,0 AS MVMT3_TYP1_LST_MVD_CD
            ,'-9999' AS AUTH_BY_CD
            --, ISNULL(UserID, '-9999') AS AUTH_BY_CD
						,@source_key AS source_key
 FROM [AW_STG].[websure].[tblClaim] cl

					LEFT JOIN AW_STG.websure.qryEDW_ClaimTransactions ClmTran -- left join here...
           ON cl.ClaimID = ClmTran.ClaimCode

AND cl.LossDate BETWEEN cl.CoverFrom AND cl.CoverTo  -- new
AND cl.CoverFrom >= '2017-12-16'

           LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
     			ON qItem.InsuredID = CASE WHEN ClmTran.ClaimCode IN (1313423, 1313513, 1313563) AND ClmTran.InsuredID IS NULL THEN 11183133 ELSE ClmTran.InsuredID END

LEFT JOIN [DM_DataStandard].[websure].[ClaimStatus] dps
	ON cl.[ClaimStatus] = dps.[WebsureStatusCode]
LEFT JOIN [AW_STG].[websure].qryEDW_Policy pol
    ON cl.PolicyID = pol.PolicyCode
WHERE	cl.[SchemeID] IN (612, 672, 692)  -- 2024-02-01 Brent Dej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
AND qItem.PremiumID IS NOT NULL
--AND pol.PolicyCode = 217723
--AND pol.PolicyCode = 215073
--1313903, GUL02085/215073_PD_30941

					--assign InsuredIds to records we don't have any for.
					UPDATE EDW_Staging.Websure.ClaimSection
					SET SECT_CD = REPLACE(SECT_CD, '-9999', '11183133')
					WHERE SECT_CD IN ('1313423_-9999')

					UPDATE EDW_Staging.Websure.ClaimSection
					SET SECT_CD = REPLACE(SECT_CD, '-9999', '11183133')
					WHERE SECT_CD IN ('1313513_-9999')
		
					UPDATE EDW_Staging.Websure.ClaimSection
					SET SECT_CD = REPLACE(SECT_CD, '-9999', '11183133')
					WHERE SECT_CD IN ('1313563_-9999')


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


