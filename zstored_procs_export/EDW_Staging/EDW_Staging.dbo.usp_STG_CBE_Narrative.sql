-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_CBE_Narrative




CREATE PROCEDURE [dbo].[usp_STG_CBE_Narrative]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_STG_CBE_Narrative]
            **   Desc:     updates table
            **   Tables:   [EDW_Staging].[dbo].STG_CBE_Narrative
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION   

    
 		
DECLARE @Total INT

DECLARE @NarrativeStageFinal TABLE
([NarrativeGroupCode] INT PRIMARY KEY,
	[NarrativeFileTypeCode] [varchar](1) NULL,
	[NarrativeFileType] [varchar](15) NULL,
	[DocumentPath] [varchar](50) NULL,
	[NarrativeText] [varchar](7500) NULL
) 

INSERT INTO @NarrativeStageFinal
(NarrativeGroupCode, NarrativeFileTypeCode, NarrativeFileType, DocumentPath, NarrativeText)
VALUES     ('-9999', '', 'Uncoded', '', 'Uncoded') 


 			
DECLARE @NarrativeLine table(
	NARR_PK_ID INT IDENTITY (1,1) PRIMARY KEY,
	[NarrativeGroupCode] [int] NOT NULL,
	NRNRSQ INT NOT NULL,
	[NarrativeFileTypeCode] [varchar](1) NULL,
	[NarrativeFileType] [varchar](15) NULL,
	[DocumentPath] [varchar](50) NULL,
	[NarrativeText] [varchar](75) NULL)
	
INSERT INTO @NarrativeLine
	
		SELECT DISTINCT tblNarGr.NGNRGU -- NarrativeGroupCode
			,tblNarLine.NRNRSQ
			
			,CASE tblNarGr.NGNRFT 
		  WHEN '' THEN '0'
		  WHEN'1' THEN '1' END as narrativefiletypecode

		  ,CASE tblNarGr.NGNRFT 
		  WHEN '' THEN 'AS400 Narrative'
		  WHEN'1' THEN 'PC Narrative' 
		  END as  narrativefiletype
		  
		  ,case tblNarGr.NGDCPT 
			when '                                                  ' then 'Uncoded' 
			else tblNarGr.NGDCPT 
			end -- doc path
			,rtrim(NRNRNR)
				
				
		FROM SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup tblNarGr
		  LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine tblNarLine
			ON tblNarGr.NGNRGU = tblNarLine.NRNRGU

		where tblNarGr.NGNRGU in (
									SELECT NRNRGU FROM SRC_GENIUS_DB.dbo.GENZNNRCHG cdc
									where cdc.collectiondate >= 
										(SELECT     CONVERT(datetime,etlData)
										FROM          EDW_STAGING.dbo._ETLControl
									WHERE      etlKey = 'CDC_Date'))		
				
		ORDER BY tblNarGr.NGNRGU
					,NRNRSQ


DECLARE @NGNRGULIST TABLE
(NGNRGU_PK_ID INT IDENTITY(1,1) PRIMARY KEY
,NGNRGU int)

INSERT INTO @NGNRGULIST (NGNRGU)
SELECT DISTINCT NarrativeGroupCode FROM @NarrativeLine			
SET @Total=@@ROWCOUNT


IF @Total >0
BEGIN
		DECLARE @Current INT
		DECLARE @MAX INT
		SET @Current=1
		SET @MAX=@Total
			WHILE @Current<=@MAX
				BEGIN
					DECLARE @NGNRGU INT
					SET @NGNRGU = (SELECT NGNRGU FROM @NGNRGULIST WHERE NGNRGU_PK_ID=@Current)
					
						
					DECLARE @CurrentLine INT
					DECLARE @MaxLine INT
					SET @CurrentLine= (SELECT MIN(NARR_PK_ID) FROM @NarrativeLine WHERE @NGNRGU =NarrativeGroupCode)
					SET @MaxLine= (SELECT Max(NARR_PK_ID) FROM @NarrativeLine WHERE @NGNRGU =NarrativeGroupCode)
					DECLARE @Narrativetext VARCHAR(2000)
					SET @Narrativetext=''
					
					WHILE @CurrentLine <=@MaxLine
						BEGIN
							SET @Narrativetext = @Narrativetext+(SELECT' ' +   rtrim(IsNull(NarrativeText,''))FROM @NarrativeLine WHERE  NARR_PK_ID=@CurrentLine)
						
						SET @CurrentLine =@CurrentLine+1	
						CONTINUE
						
						END
				
						INSERT INTO @NarrativeStageFinal 
						([NarrativeGroupCode]
						, [NarrativeFileTypeCode]
						, [NarrativeFileType] 
						, [DocumentPath]
						, [NarrativeText])	
							SELECT  DISTINCT [NarrativeGroupCode]	
									, [NarrativeFileTypeCode] 
									, [NarrativeFileType] 
									, [DocumentPath]
									, LTRIM(replace(replace(replace(replace(REPLACE(isnull(case SUBSTRING(@Narrativetext,1,2000) when  '.   ' then 'Uncoded' else SUBSTRING(@Narrativetext,1,2000) end,'Uncoded'),',',''),'"',''),':',''),';',''),char(13),''))
									FROM @NarrativeLine
									WHERE [NarrativeGroupCode]=@NGNRGU
				
				SET @Current=@Current +1
				CONTINUE
				END
		




END
TRUNCATE TABLE [EDW_Staging].[dbo].STG_CBE_Narrative

	IF (SELECT COUNT(*) from	@NarrativeStageFinal)>1	--more than just the initial -9999 value is there
	BEGIN
		
		INSERT INTO [EDW_Staging].[dbo].[STG_CBE_Narrative]
           ([NarrativeGroupCode]
           ,[NarrativeFileTypeCode]
           ,[NarrativeFileType]
           ,[DocumentPath]
           ,[NarrativeText])
           
			   SELECT [NarrativeGroupCode]
					   ,[NarrativeFileTypeCode]
					   ,[NarrativeFileType]
					   ,[DocumentPath]
					   ,[NarrativeText]
			   FROM @NarrativeStageFinal
		
	END	
                                                                                                
                                /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END




