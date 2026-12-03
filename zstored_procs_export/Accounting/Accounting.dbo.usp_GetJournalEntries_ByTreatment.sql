-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetJournalEntries_ByTreatment




CREATE Procedure [dbo].[usp_GetJournalEntries_ByTreatment] 				
				@SubjectArea  varchar(25),
				@Period			 varchar(07),
				@LegalEntity	 varchar(15), 
				@FileSuffix		 varchar(03),
				@Treatment	 varchar(25) 	
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetJournalEntries_ByTreatment] 
**     Desc:    Gets the Journal Entries  results for any given 
**                 By Subject Area, Period, Legal Entity, FileSuffix and Treatment Name
**                 If Treatment = ALL then all treatment types will be selected
** 
**     Tables:  dbo.vw_SunGL_JournalEntries - View of dbo subledger and dbo subledger suspense tables
**            
**		Used By the LG_SUNGL SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		




If RTrim(Upper(@Treatment)) = 'ALL'
		Begin
					SELECT [Account Code] 
						  + [Filler1] 
						  + [Account Period] 
						  + [Transaction Date] 
						  + [Filler2]
						  + [Record Type]  
						  + [Source] 
						  + [Journal #] 
						  + [Line] 
						  + [Filler3] 
						  + [Amount]    
						  + [DR\CR] 
						  + [Alloc Mark] 
						  + [Journal Type] 
						  + [Journal Source]  
						  + [Trans Ref] 
						  + [Filler4] 
						  + Cast([Description] AS CHAR(25))  
						  + [Entry Date] 
						  + [Entry Period] 
						  + [Due Date] 
						  + [Payment] 
						  + [Alloc ref] 
						  + [P\A date] 
						  + [P\A Period] 
						  + [Filler7]
						  + [Asset Code] 
						  + [Filler5] 
						  + [Conversion Code] 
						  + [Conversion Rate]  
						  + [Filler8] 
						  + [Other Amount] 
						  + [Filler10]
						  + [Dec Places]
						  + [Operator ID] 
						  + [Nxt Pd Rev] 
						  + [text linked] 
						  + [Rough] 
						  + [In Use] 
						  + [Analysis Code 0] 
						  + [Analysis Code 1] 
						  + [Analysis Code 2] 
						  + [Analysis Code 3] 
						  + [Analysis Code 4] 
						  + [Analysis Code 5] 
						  + [Analysis Code 6] 
						  + [Analysis Code 7]  
						  + [Analysis Code 8] 
						  + [Analysis Code 9] 
						  + [Post Date] 
						  + [Filler6] 
							as OutRec
					   FROM [dbo].[vw_SunGL_JournalEntries]
					Where SubjectArea	=  @SubjectArea
					 and  Period				=  @Period 
					 and LegalEntity		=  @LegalEntity
					 and FileSuffix			=  @FileSuffix 
					 and Treatment		=  @Treatment 
					ORDER BY
						  [Analysis Code 0]
						  ,[Analysis Code 1]
						  ,[Analysis Code 2]
						  ,[Analysis Code 3]
						  ,[Analysis Code 4]
						  ,[Analysis Code 5]
						  ,[Analysis Code 6]
						  ,[Analysis Code 7]
						  ,[Analysis Code 8]
						  ,[Analysis Code 9]
						  ,[DR\CR]
			End			  
	ELSE
			Begin	
				SELECT [Account Code] 
						  + [Filler1] 
						  + [Account Period] 
						  + [Transaction Date] 
						  + [Filler2]
						  + [Record Type]  
						  + [Source] 
						  + [Journal #] 
						  + [Line] 
						  + [Filler3] 
						  + [Amount]    
						  + [DR\CR] 
						  + [Alloc Mark] 
						  + [Journal Type] 
						  + [Journal Source]  
						  + [Trans Ref] 
						  + [Filler4] 
						  + Cast([Description] AS CHAR(25))  
						  + [Entry Date] 
						  + [Entry Period] 
						  + [Due Date] 
						  + [Payment] 
						  + [Alloc ref] 
						  + [P\A date] 
						  + [P\A Period] 
						  + [Filler7]
						  + [Asset Code] 
						  + [Filler5] 
						  + [Conversion Code] 
						  + [Conversion Rate]  
						  + [Filler8] 
						  + [Other Amount] 
						  + [Filler10]
						  + [Dec Places]
						  + [Operator ID] 
						  + [Nxt Pd Rev] 
						  + [text linked] 
						  + [Rough] 
						  + [In Use] 
						  + [Analysis Code 0] 
						  + [Analysis Code 1] 
						  + [Analysis Code 2] 
						  + [Analysis Code 3] 
						  + [Analysis Code 4] 
						  + [Analysis Code 5] 
						  + [Analysis Code 6] 
						  + [Analysis Code 7]  
						  + [Analysis Code 8] 
						  + [Analysis Code 9] 
						  + [Post Date] 
						  + [Filler6] 
							as OutRec
					   FROM [dbo].[vw_SunGL_JournalEntries]
					Where SubjectArea	=  @SubjectArea
					 and  Period				=  @Period 
					 and LegalEntity		=  @LegalEntity
					 and FileSuffix			=  @FileSuffix 
					ORDER BY
						  [Analysis Code 0]
						  ,[Analysis Code 1]
						  ,[Analysis Code 2]
						  ,[Analysis Code 3]
						  ,[Analysis Code 4]
						  ,[Analysis Code 5]
						  ,[Analysis Code 6]
						  ,[Analysis Code 7]
						  ,[Analysis Code 8]
						  ,[Analysis Code 9]
						  ,[DR\CR]				  
		End


If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed for Query from dbo.[usp_GetJournalEntries_ByTreatment]'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 


