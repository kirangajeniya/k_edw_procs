-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_ProductGroup


--SELECT * FROM edw_staging.Genius.ProductGroup WHERE SectionName = 'Uncoded'

CREATE   PROCEDURE  [Genius].[usp_load_ProductGroup]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Created the stored proc
**								
**************************************************************************************************/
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

		TRUNCATE TABLE Genius.ProductGroup

        INSERT INTO Genius.ProductGroup (
			[ProductGroupCode],
			[ProductGroupName],
			[ProductDepartmentCode],
			[ProductDepartmentName],
			[SectionCode],
			[SectionName]
		) 		
		SELECT  distinct 
		case SUBSTRING(ENC1CD,1,1) 
			WHEN 'C' THEN 'CAS' 
			WHEN 'P' THEN 'PRO'
			WHEN 'F' THEN 'PRO'
			ELSE '-9999'
		END AS ProductGroupCode,
		case SUBSTRING(ENC1CD,1,1) 
			WHEN 'C' THEN 'CASUALTY' 
			WHEN 'P' THEN 'PROPERTY'
			WHEN 'F' THEN 'PROPERTY'
			ELSE 'Uncoded'
		END AS ProductGroupName,
		TRIM(ENC1CD) AS ProductDepartmentCode, TRIM(C1C1DS) AS ProductDepartmentName, TRIM(ENC1CD) + TRIM(ENC2CD) AS SectionCode
		--, ISNULL(C2C2DS,'Uncoded') AS SectionName
    , COALESCE(C2C2DS,(TRIM(C1C1DS)),'Uncoded') AS SectionName
    
		FROM src_genius_db.dbo.ZUENDF00_SectionDetEndorsement Z_SDE
		LEFT OUTER JOIN src_genius_db.dbo.ZHC1DF00_Class1 AS Z_C1 ON Z_SDE.ENC1CD = Z_C1.C1C1CD
		LEFT OUTER JOIN src_genius_db.dbo.ZHC2DF00_Class2 AS Z_C2 ON Z_SDE.ENC2CD = Z_C2.C2C2CD 
		where ENC1CD <> ' ' 
    --AND ISNULL(C2C2DS,'Uncoded') = 'Uncoded'
    ORDER BY 1, 2, 3, 4, 5, 6 ;
/*
SELECT db.be_id, db.PLCY_PROD_SECT_CD, db.be_name, 
cog.be_id, cog.sect_cd, cog.be_name AS COGNOS_BE_NAME, 
cog.old_be_id, cog.old_plcy_sect_be_id
 FROM edw_preprod.dbo.att_plcy_prod_sect db
 JOIN edw_preprod.cognos.att_plcy_prod_sect cog
 ON db.be_id = cog.old_plcy_sect_be_id
 AND db.END_DATE = cog.END_DATE
WHERE 1 = 1
--AND db.be_id = '7056671'
AND db.be_name COLLATE DATABASE_DEFAULT != cog.be_name
--AND db.PLCY_PROD_SECT_CD COLLATE DATABASE_DEFAULT != cog.sect_cd
AND db.END_DATE = '9999-12-31 00:00:00.000'
ORDER BY db.PLCY_PROD_SECT_CD, db.be_name

SELECT  *
            FROM   edw_preprod.cognos.att_plcy_prod_sect 
            WHERE   update_mpd = 1
*/

		--INSERT INTO Genius.ProductGroup (
		--	[CompanyCode],
		--	[NAICCode]
		--)
		--VALUES ('-9999','Uncoded','Uncoded','Uncoded','Uncoded','Uncoded')

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.ProductGroup
	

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
	

