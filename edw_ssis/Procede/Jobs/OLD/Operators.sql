USE [msdb]
GO

/****** Object:  Operator [Procede Group]    Script Date: 3/4/2024 8:36:49 AM ******/
EXEC msdb.dbo.sp_add_operator @name=N'Procede Group', 
		@enabled=1, 
		@weekday_pager_start_time=0, 
		@weekday_pager_end_time=235959, 
		@saturday_pager_start_time=0, 
		@saturday_pager_end_time=235959, 
		@sunday_pager_start_time=120000, 
		@sunday_pager_end_time=235959, 
		@pager_days=0, 
		@email_address=N'Vladimir.Savchuk@awacexternal.com;Vsevolod.Posviatenko@awacexternal.com;Brent.Dej@awacservices.com', 
		@category_name=N'[Uncategorized]'
GO

