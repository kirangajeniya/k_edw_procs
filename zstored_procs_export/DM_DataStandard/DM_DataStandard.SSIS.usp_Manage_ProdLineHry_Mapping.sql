-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Manage_ProdLineHry_Mapping


CREATE Procedure [SSIS].[usp_Manage_ProdLineHry_Mapping]
	(
		@strOperationType Varchar(50)
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Manage_ProdLineHry_Mapping
* Description: Generates result set for Manaaging Prod LIne Hry
* Input Parameters:	
		@strMappingTableName 
* Output Parameters: Resultset

Execution:
	Exec usp_Manage_ProdLineHry_Mapping <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 05/09/12	Vikram Bade			1.00			Initial Procedure Development
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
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
	--Declare Variables
	Declare @RSCountTable Table
	(	
		MappingTable Varchar(50) NOT NULL,
		PendingCodeValue Varchar(50) NULL,
		PendingCodeDescription Varchar(255) NULL
	);
	Declare @PrdHryTable Table
	(	
		ProdHryID Int identity(1,1),
		EDWProductLine Varchar(50) NOT NULL,
		ProcedeProductLine Varchar(6) NULL,
		EDWCoverageLine Varchar(50) NULL,
		ProcedeCoverageLine Varchar(6) NULL,
		EDWCoverageSubLine Varchar(50) NULL,
		ProcedeCoverageSubLineCode Varchar(6) NULL,
		EntryDate DateTime NULL
	);	

	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

			If @strOperationType = 'GET'
				Begin
							--Pick up PHry where the data is there both in dbo.ProductLineHierarchy and Procede.ProductLineHierarchy but Active = False in Procede.ProductLineHierarchy
							Select
									1 Qry,PLH.ProductLineCodeValue EDWProductLine
									,PPLM.ProductLineCode ProcedeProductLine
									,PLH.CoverageLineCodeValue EDWCoverageLine
									,PCLM.CoverageLineCode ProcedeCoverageLine
									,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
									,isNull(PCSM.CoverageSubLineCode,'') ProcedeCoverageSubLine
									From ProductLineHierarchy PLH
										Left Outer Join Procede.ProductLineMap PPLM
											on PPLM.ProductLineCode = PLH.ProductLineCodeValue
										Left Outer Join Procede.CoverageLineMap PCLM
											on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
										Left Outer Join Procede.CoverageSubLineMap PCSM
											on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
										Left Outer Join Procede.ProductLineHierarchy PPLH
											on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
											And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
											And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
									Where 
									(PLH.Active = 1 And PPLH.Active = 0) And PLH.ProductLineHierarchyID is NOT NULL
						UNION ALL
							--Pick up PHry where we have a new PLine, CLine or CSLine which has not been Mapped Yet.
							Select
									2 Qry,PLH.ProductLineCodeValue EDWProductLine
									,PPLM.ProcedeProductLineCode ProcedeProductLine
									,PLH.CoverageLineCodeValue EDWCoverageLine
									,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
									,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
									,isNull(PCSLM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLineCode
									From ProductLineHierarchy PLH
										 Left Outer Join Procede.ProductLineMap  PPLM on PPLM.ProductLineCode = PLH.ProductLineCodeValue
										 Left Outer Join Procede.CoverageLineMap  PCLM on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
										 Left Outer Join Procede.CoverageSubLineMap  PCSLM on PCSLM.CoverageSubLineCode = PLH.CoverageSubLineCodeValue
									Where 
									PLH.Active = 1
									And (PPLM.ProcedeProductLineCode = '###' OR PCLM.ProcedeCoverageLineCode = '###' OR isNull(PCSLM.ProcedeCoverageSubLineCode,'') = '###')	
						UNION ALL
							--Pick up PHry Where we have it in dbo.ProductLineHierarchy but NOT in Procede.ProductLineHierarchy
							Select
								3 Qry,PLH.ProductLineCodeValue EDWProductLine
								,PPLM.ProcedeProductLineCode ProcedeProductLine
								,PLH.CoverageLineCodeValue EDWCoverageLine
								,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
								,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
								,isNull(PCSM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLine
								From ProductLineHierarchy PLH
									Left Outer Join Procede.ProductLineMap PPLM
										on PPLM.ProductLineCode = PLH.ProductLineCodeValue
									Left Outer Join Procede.CoverageLineMap PCLM
										on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
									Left Outer Join Procede.CoverageSubLineMap PCSM
										on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
									Left Outer Join Procede.ProductLineHierarchy PPLH
										on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
										And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
										And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
								Where PLH.Active = 1
								And PPLH.ProductLineHierarchyID is NULL
								And (PPLM.ProcedeProductLineCode != '###' AND PCLM.ProcedeCoverageLineCode != '###' AND isNull(PCSM.ProcedeCoverageSubLineCode,'') != '###')			
				End
				
			If @strOperationType = 'UPDATE'
				Begin
							--Update to Handle data where the Hry is both in dbo.ProductLineHierarchy and Procede.ProductLineHierarchy but Active = False in Procede.ProductLineHierarchy
							Update PPLH
										Set PPLH.Active = 1
										From ProductLineHierarchy PLH
											Left Outer Join Procede.ProductLineMap PPLM
												on PPLM.ProductLineCode = PLH.ProductLineCodeValue
											Left Outer Join Procede.CoverageLineMap PCLM
												on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
											Left Outer Join Procede.CoverageSubLineMap PCSM
												on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
											Left Outer Join Procede.ProductLineHierarchy PPLH
												on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
												And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
												And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
										Where 
										(PLH.Active = 1 And PPLH.Active = 0) And PLH.ProductLineHierarchyID is NOT NULL
							
							--Update to Handle data where we have a new PLine, CLine or CSLine which has not been Mapped Yet.
							--We do not need to perform any action here as without mapping, we cannot insert into Hry Table
		
							--Insert to handle data Where we have it in dbo.ProductLineHierarchy but NOT in Procede.ProductLineHierarchy
							INSERT INTO [DM_DataStandard].[Procede].[ProductLineHierarchy]
									   ([ProductLineCodeValue]
									   ,[CoverageLineCodeValue]
									   ,[CoverageSubLineCodeValue]
									   ,[Active]
									   )	
									Select
										PPLM.ProcedeProductLineCode ProcedeProductLine
										,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
										,isNull(PCSM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLine
										,1 Active
										From ProductLineHierarchy PLH
											Left Outer Join Procede.ProductLineMap PPLM
												on PPLM.ProductLineCode = PLH.ProductLineCodeValue
											Left Outer Join Procede.CoverageLineMap PCLM
												on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
											Left Outer Join Procede.CoverageSubLineMap PCSM
												on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
											Left Outer Join Procede.ProductLineHierarchy PPLH
												on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
												And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
												And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
										Where PLH.Active = 1
										And PPLH.ProductLineHierarchyID is NULL
										And (PPLM.ProcedeProductLineCode != '###' AND PCLM.ProcedeCoverageLineCode != '###' AND isNull(PCSM.ProcedeCoverageSubLineCode,'') != '###')
										

			
							--Pick up PHry where the data is there both in dbo.ProductLineHierarchy and Procede.ProductLineHierarchy but Active = False in Procede.ProductLineHierarchy
							Select
									1 Qry,PLH.ProductLineCodeValue EDWProductLine
									,PPLM.ProductLineCode ProcedeProductLine
									,PLH.CoverageLineCodeValue EDWCoverageLine
									,PCLM.CoverageLineCode ProcedeCoverageLine
									,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
									,isNull(PCSM.CoverageSubLineCode,'') ProcedeCoverageSubLine
									From ProductLineHierarchy PLH
										Left Outer Join Procede.ProductLineMap PPLM
											on PPLM.ProductLineCode = PLH.ProductLineCodeValue
										Left Outer Join Procede.CoverageLineMap PCLM
											on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
										Left Outer Join Procede.CoverageSubLineMap PCSM
											on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
										Left Outer Join Procede.ProductLineHierarchy PPLH
											on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
											And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
											And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
									Where 
									(PLH.Active = 1 And PPLH.Active = 0) And PLH.ProductLineHierarchyID is NOT NULL
						UNION ALL
							--Pick up PHry where we have a new PLine, CLine or CSLine which has not been Mapped Yet.
							Select
									2 Qry,PLH.ProductLineCodeValue EDWProductLine
									,PPLM.ProcedeProductLineCode ProcedeProductLine
									,PLH.CoverageLineCodeValue EDWCoverageLine
									,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
									,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
									,isNull(PCSLM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLineCode
									From ProductLineHierarchy PLH
										 Left Outer Join Procede.ProductLineMap  PPLM on PPLM.ProductLineCode = PLH.ProductLineCodeValue
										 Left Outer Join Procede.CoverageLineMap  PCLM on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
										 Left Outer Join Procede.CoverageSubLineMap  PCSLM on PCSLM.CoverageSubLineCode = PLH.CoverageSubLineCodeValue
									Where 
									PLH.Active = 1
									And (PPLM.ProcedeProductLineCode = '###' OR PCLM.ProcedeCoverageLineCode = '###' OR isNull(PCSLM.ProcedeCoverageSubLineCode,'') = '###')	
						UNION ALL
							--Pick up PHry Where we have it in dbo.ProductLineHierarchy but NOT in Procede.ProductLineHierarchy
							Select
								3 Qry,PLH.ProductLineCodeValue EDWProductLine
								,PPLM.ProcedeProductLineCode ProcedeProductLine
								,PLH.CoverageLineCodeValue EDWCoverageLine
								,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
								,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
								,isNull(PCSM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLine
								From ProductLineHierarchy PLH
									Left Outer Join Procede.ProductLineMap PPLM
										on PPLM.ProductLineCode = PLH.ProductLineCodeValue
									Left Outer Join Procede.CoverageLineMap PCLM
										on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
									Left Outer Join Procede.CoverageSubLineMap PCSM
										on isNull(PCSM.CoverageSubLineCode,'') = isNull(PLH.CoverageSubLineCodeValue,'')
									Left Outer Join Procede.ProductLineHierarchy PPLH
										on PPLM.ProcedeProductLineCode = PPLH.ProductLineCodeValue
										And PCLM.ProcedeCoverageLineCode = PPLH.CoverageLineCodeValue
										And isNull(PCSM.ProcedeCoverageSubLineCode,'') = PPLH.CoverageSubLineCodeValue
								Where PLH.Active = 1
								And PPLH.ProductLineHierarchyID is NULL
								And (PPLM.ProcedeProductLineCode != '###' AND PCLM.ProcedeCoverageLineCode != '###' AND isNull(PCSM.ProcedeCoverageSubLineCode,'') != '###')			
					
				End	
								
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

    END TRY
    
BEGIN CATCH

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

