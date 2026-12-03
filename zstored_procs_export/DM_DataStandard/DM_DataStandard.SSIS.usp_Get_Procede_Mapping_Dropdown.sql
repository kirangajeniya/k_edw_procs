-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Get_Procede_Mapping_Dropdown


CREATE Procedure [SSIS].[usp_Get_Procede_Mapping_Dropdown]
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Get_Procede_Mapping_Dropdown
* Description: Generates a Result set which has list of Tables which have any type of Pending Mapping between EDW and Procede
* Input Parameters:	
		None 
* Output Parameters: Result Set

Execution:
	Exec usp_Get_Procede_Mapping_Dropdown <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/09/12	Vikram Bade			1.00			Initial Procedure Development
* 05/09/12	Vikram Bade			1.01			Added Product Line Hry to the Dropdown
* 06/14/12	Vikram Bade			1.08			Update the Profit Center mapping to use dbo.Branch.
* 08/07/12	Vikram Bade			1.09			Added Geographic Area Mapping
* 09/27/12	Vikram Bade			1.10			Added ASLOB Mapping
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
			MapTableID Int identity(1,1),
			MappingTable Varchar(50) NOT NULL,
			PendCount int Default(0) NULL
		);

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

				--Insert all types of mapping tables into table
				Insert Into @RSCountTable(MappingTable) Values('Branch')
				Insert Into @RSCountTable(MappingTable) Values('Catastrophe') 
				Insert Into @RSCountTable(MappingTable) Values('Country')
				Insert Into @RSCountTable(MappingTable) Values('Coverage Line')
				Insert Into @RSCountTable(MappingTable) Values('Coverage Sub Line')
				Insert Into @RSCountTable(MappingTable) Values('Currency')
				Insert Into @RSCountTable(MappingTable) Values('Region')
				Insert Into @RSCountTable(MappingTable) Values('Legal Entity') 
				Insert Into @RSCountTable(MappingTable) Values('Cause Of Loss')
				Insert Into @RSCountTable(MappingTable) Values('Product Line')
				Insert Into @RSCountTable(MappingTable) Values('Product Line Hierarchy')
				Insert Into @RSCountTable(MappingTable) Values('Profit Center') -- No DFT
				Insert Into @RSCountTable(MappingTable) Values('Risk Type') -- No DFT
				Insert Into @RSCountTable(MappingTable) Values('State')
				Insert Into @RSCountTable(MappingTable) Values('Transaction Type')
				Insert Into @RSCountTable(MappingTable) Values('Geographic Area')
				Insert Into @RSCountTable(MappingTable) Values('ASLOB')

				--Update the table for Added, Updated and Deleted Counts for Branch
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.BranchMap PBM
									Inner Join Branch BR on BR.CodeValue = PBM.BranchCode
								Where PBM.ProcedeBranchCode  = '###')				
					Where MappingTable = 'Branch'
					
				--Update the table for Added, Updated and Deleted Counts for Catastrophe
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CatastropheMap PBM
									Inner Join Catastrophe BR on BR.CodeValue = PBM.CatastropheCode
								Where PBM.ProcedeCatastropheCode  = '###')				
					Where MappingTable = 'Catastrophe'
							

				--Update the table for Added, Updated and Deleted Counts for Country	
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CountryMap PBM
									Inner Join Country BR on BR.CodeValue = PBM.CountryCode
								Where PBM.ProcedeCountryCode  = '###')				
					Where MappingTable = 'Country'

				--Update the table for Added, Updated and Deleted Counts for Coverage Line	
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CoverageLineMap PBM
									Inner Join CoverageLine BR on BR.CodeValue = PBM.CoverageLineCode
								Where PBM.ProcedeCoverageLineCode  = '###')				
					Where MappingTable = 'Coverage Line'
					
					--Update the table for Added, Updated and Deleted Counts for Coverage Sub Line	
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CoverageSubLineMap PBM
									Inner Join CoverageSubLine BR on BR.CodeValue = PBM.CoverageSubLineCode
								Where PBM.ProcedeCoverageSubLineCode  = '###')				
					Where MappingTable = 'Coverage Sub Line'	
					
				--Update the table for Added, Updated and Deleted Counts for Currency	
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CurrencyMap PBM
									Inner Join Currency BR on BR.CodeValue = PBM.CurrencyCode
								Where PBM.ProcedeCurrencyCode  = '###')				
					Where MappingTable = 'Currency'
							
				--Update the table for Added, Updated and Deleted Counts for Region
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.RegionMap PBM
									Inner Join Region BR on BR.CodeValue = PBM.RegionCode
								Where PBM.ProcedeRegionCode  = '###')				
					Where MappingTable = 'Region'
											
				--Update the table for Added, Updated and Deleted Counts for Legal Entity	
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.LegalEntityMap PBM
									Inner Join LegalEntity BR on BR.CodeValue = PBM.LegalEntityCode
								Where PBM.ProcedeLegalEntityCode  = '###')				
					Where MappingTable = 'Legal Entity'
										
				
				--Update the table for Added, Updated and Deleted Counts for Cause Of Loss
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.CauseOfLossMap PBM
									Inner Join CauseOfLoss BR on BR.CodeValue = PBM.CauseOfLossCode
								Where PBM.ProcedeCauseOfLossCode  = '###')
					Where MappingTable = 'Cause Of Loss'
						
				--Update the table for Added, Updated and Deleted Counts for Product Line
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.ProductLineMap PBM
									Inner Join ProductLine BR on BR.CodeValue = PBM.ProductLineCode
								Where PBM.ProcedeProductLineCode  = '###')				
					Where MappingTable = 'Product Line'
					
			
					
				--Update the table for Added, Updated and Deleted Counts for Profit Center
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.ProfitCenterMap PBM
									Inner Join Branch BR on BR.CodeValue = PBM.ProfitCenterCode
								Where PBM.ProcedeProfitCenterCode  = '###')				
					Where MappingTable = 'Profit Center'
					
				
				--Update the table for Added, Updated and Deleted Counts for Risk Type
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.RiskTypeMap PBM
									Inner Join RiskType BR on BR.CodeValue = PBM.RiskTypeCode
								Where PBM.ProcedeRiskTypeCode  = '###')				
				Where MappingTable = 'Risk Type'
													
				--Update the table for Added, Updated and Deleted Counts for State
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.StateMap PBM
									Inner Join State BR on BR.CodeValue = PBM.StateCode
								Where PBM.ProcedeStateCode  = '###')				
					Where MappingTable = 'State'
					
				--Update the table for Added, Updated and Deleted Counts for Transaction Type
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.TransactionTypeMap PBM
									Inner Join TransactionType BR on BR.CodeValue = PBM.TransactionTypeCode
								Where PBM.ProcedeTransactionTypeCode  = '###')				
					Where MappingTable = 'Transaction Type'
					
				--Update the table for Added, Updated and Deleted Counts for Transaction Type
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.GeographicAreaMap PBM
									Inner Join dbo.GeographicArea BR on BR.CodeValue = PBM.GeographicAreaCode
								Where PBM.ProcedeGeographicAreaCode  = '###')				
					Where MappingTable = 'Geographic Area'		

				--Update the table for Added, Updated and Deleted Counts for Transaction Type
				Update @RSCountTable
					Set PendCount = (Select Count(*) Cnt From Procede.ASLOBMap PBM
									Inner Join dbo.ASLOB BR on BR.CodeValue = PBM.ASLOBCode
								Where PBM.ProcedeASLOBCode  = '###')				
					Where MappingTable = 'ASLOB'									
				
				
				--Update the table for Added, Updated and Deleted Counts for Transaction Type
				Update @RSCountTable
					Set PendCount = (
											Select COUNT(*) Cnt from
											(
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
											) ProdHryCount
									)				
					Where MappingTable = 'Product Line Hierarchy'
										
		Select MappingTable from @RSCountTable Where PendCount > 0 Order by MappingTable

        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		--EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
  --         @pn_rows_processed = @vn_rows_processed,
  --         @pdt_data_datetime = @vdt_data_datetime,
  --         @pdt_process_start_datetime = @vdt_process_start_datetime,
  --         @pdt_process_end_datetime = @vdt_process_end_datetime,
  --         @pn_error_number = @vn_error, @ps_comment = NULL,
  --         @pn_max_processed_event_id = @vn_max_event_id						
						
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

