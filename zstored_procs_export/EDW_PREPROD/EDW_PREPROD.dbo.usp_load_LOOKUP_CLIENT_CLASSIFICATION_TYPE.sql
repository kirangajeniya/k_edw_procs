-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE


--EXEC dbo.usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE

CREATE PROCEDURE dbo.usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_CLIENT_CLASSIFICATION_TYPE.
  **          And is called by: EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/14/2019	Robert Mc Gonigle  Initial version.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

          --SELECT * FROM EDW_PREPROD.[dbo].[LOOKUP_CLIENT_CLASSIFICATION_TYPE]

          TRUNCATE TABLE EDW_PREPROD.[dbo].[LOOKUP_CLIENT_CLASSIFICATION_TYPE]

INSERT INTO EDW_PREPROD.[dbo].[LOOKUP_CLIENT_CLASSIFICATION_TYPE]
                    ( PolicyNumber ,
                      ClientClassificationTypeCode ,
                      ClientClassificationTypeDescription
                    )
SELECT DISTINCT  p.PolicyNumber ,
                                p.ClientClassificationTypeCode ,
                                p.ClientClassificationTypeDescription
                       FROM     ( SELECT    p.sPolicyReference AS PolicyNumber ,
                                            crf.sCode AS ClientClassificationTypeCode ,
                                            crf.sDescription AS ClientClassificationTypeDescription ,
                                            pa.nVersion ,
                                            RANK() OVER ( PARTITION BY p.sPolicyReference ORDER BY pa.nVersion DESC ) AS rnk
                                  FROM      AW_SRC.openbox_insight.Policy p
                                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo ON p.sPolicyReference = llo.PolicyNumber COLLATE DATABASE_DEFAULT
                                            LEFT JOIN AW_SRC.openbox_insight.PolicyActivity pa ON p.lPolicyKey = pa.lPolicyKey
                                            LEFT JOIN AW_SRC.openbox_insight.ClientClassificationType crf ON pa.lClientClassificationKey = crf.lClientClassificationTypeKey
                                  WHERE     crf.sDescription IS NOT NULL
                                ) p
                       WHERE    rnk = 1

UNION
--websure
         SELECT DISTINCT pol.PolicyCode AS PolicyNumber
         , UPPER((SUBSTRING((CASE WHEN NULLIF(s.InsuredType, '') IS NULL THEN 'N/A' ELSE s.InsuredType END), 1, 3))) AS ClientClassificationTypeCode
         , CASE WHEN NULLIF(s.InsuredType, '') IS NULL THEN 'N/A' ELSE s.InsuredType END AS ClientClassificationTypeDescription
         FROM EDW_Staging.websure.Policy pol
         LEFT JOIN AW_Stg.websure.qryEDW_Policy s
         ON pol.PolicyCode = (LTRIM(RTRIM((CAST(ISNULL((NULLIF(s.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(s.PolicyCode, '-9999') AS  VARCHAR(10))))))
         WHERE s.InsuredType IS NOT NULL

--Genius
UNION

        SELECT DISTINCT mst.MAPORF as PolicyNumber
                 , UPPER((SUBSTRING((CASE WHEN NULLIF(ccl.CVV235, '') IS NULL THEN 'N/A' ELSE ccl.CVV235 END), 1, 3))) AS ClientClassificationTypeCode
                 , CASE WHEN NULLIF(ccl.CVV235, '') IS NULL THEN 'N/A' ELSE ccl.CVV235 END AS ClientClassificationTypeDescription
        from SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
        inner join SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov on mst.MAMANU = cov.COMANU and mst.MAMASE = cov.COMASE
        inner join SRC_GENIUS_DB.dbo.ZUM0DF00 edl on cov.COMANU = edl.M0MANU AND cov.COMASE = edl.M0MASE AND cov.CORKRS = edl.M0RKRS AND cov.COSDSQ = edl.M0SDSQ AND cov.COCVSQ = edl.M0CVSQ
        inner join SRC_GENIUS_DB.dbo.ZUMYDF00 ext on edl.M0EDSG = ext.MYEDSG
        left join SRC_GENIUS_DB.dbo.ZHAVDF00_Value pfo on mst.MAMA2W = pfo.AVVLCD and mst.MAMA2V = pfo.AVAVCD
        left join SRC_GENIUS_DB.dbo.ZHCVDF00 rgl on ext.MYCO01 = rgl.CVV243 and rgl.CVVG01 = 'RG'
        left join SRC_GENIUS_DB.dbo.ZHCVDF00 pfn on ext.MYCO02 = pfn.CVV243 and pfn.CVVG01 = 'PF'
        left join SRC_GENIUS_DB.dbo.ZHCVDF00 ccl on ext.MYCO04 = ccl.CVV243 and ccl.CVVG01 = 'CS'
        where cov.COCTCO = 'PREM' AND cov.COCVA1 <> 0 AND cov.COSDSQ = '001' AND ext.MYEDDC = 'PRMDTL' AND ccl.CVV235 IS NOT NULL


		/*Gather info for etl_controller*/
			
        --SET @vn_rows_processed = ROWCOUNT_BIG()
        SELECT @vn_rows_processed = COUNT(*) FROM EDW_PREPROD.[dbo].[LOOKUP_CLIENT_CLASSIFICATION_TYPE]
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

