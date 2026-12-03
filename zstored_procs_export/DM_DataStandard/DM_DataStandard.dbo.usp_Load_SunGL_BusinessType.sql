-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Load_SunGL_BusinessType




CREATE Procedure [dbo].[usp_Load_SunGL_BusinessType] 
								
as				

Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0					  

  
--/**********************************************************************************
--**     Name:   [dbo].[usp_Load_SunGL_BusinessType] 
--**     Desc:    Inserts, Update  to the SUNGL.BusinessType Table 
--** 
--** ----------------------------------------------------------------------------------------
--** Use this procedure to Insert New and update existing including inactivating SUNGL Business Type Rows from
--**  SRC_SUN_DB.dbo.SSRFANV
--** ----------------------------------------------------------------------------------------  
--**   Tables:
--**	   SRC_SUN_DB.dbo.SSRFANV        
--**
--**     Date:         Author:              Description:
--**     ----------    ------------         -------------------------------------
--**     03/29/2010   CJ				          Initial Version
--**
--**********************************************************************************/
 
-----------------------------------------  Insert\Update  -------------------------------------------------------
--  This is the normal Insert if not exists and update if it does logic for inserts and updates
--  For deletes - the source system does Physical Deletes and we do Logical Deletes.
--  so check for any rows that exist in the target that do not exist in the source and then 
--  update Active Indicator to a 0 on the target to handle the delete 
--  The merge will not work because the row is already gone from the source so there is nothing to match on
--  Use an regular update to do the logical delete if the row exisits on the target but is not on the source  
------------------------------------------------------------------------------------------------------------------
 
	MERGE  SunGL.BusinessType as target 										-- target table
        USING (Select Code, Name 
					from  SRC_SUN_DB.dbo.SSRFANV  							-- source table
					Where SUN_DB = 'DNA'
						and CATEGORY = 'T1'
						and CODE not in ('','0') 
					) as Source 				
		on source.Code = target.CodeValue
		When Matched and (source.name <> target.[description]) then 
			  UPDATE SET  
						   [Description]  =  source.Name
						  ,[UpdateDate]  = getdate()
						  ,[ETLLoadID]    = 0			
		 WHEN NOT MATCHED THEN
						INSERT ([CodeValue],[Description],[Active],[EntryDate],[UpdateDate],[ETLLoadID])               
						VALUES (cast(CODE as varchar(10)), NAME,1, getdate(), Null, 0 );
         --OUTPUT $action; 
            
        
       		If @@Error <> 0 
               Begin 
		  		Set @ErrorMessage =  'Insert\Update Failed for table DM_DataStandard.SunGL.BusinessType from proc   [dbo].[usp_Load_SunGL_BusinessType]  '  
				Set @ErrorSeverity = 16
				Set @ErrorState = 1	
				RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
				end 							
	----------------------------------------------------  Delete ---------------------------------------------------------------								 
					
			UPDATE SunGL.BusinessType  
			Set  [Active] = 0 
				  ,[UpdateDate] = getdate()											--Deactivate the row 
				  ,[ETLLoadID]    = 0	
			Where CodeValue not in (Select 	Code 	
												from  SRC_SUN_DB.dbo.SSRFANV  							-- source table
												Where SUN_DB = 'DNA'
													and CATEGORY = 'T1'
													and CODE not in ('','0'))      

       		If @@Error <> 0 
               Begin 
		  		Set @ErrorMessage =  'Logical Delete Failed for table DM_DataStandard.SunGL.BusinessType from proc   [dbo].[usp_Load_SunGL_BusinessType]  '  
				Set @ErrorSeverity = 16
				Set @ErrorState = 1	
				RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
				end 				
-----------------------------------------------------------------------------------------------------------------------	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 


