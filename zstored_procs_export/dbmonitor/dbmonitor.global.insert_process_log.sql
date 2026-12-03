-- Database: dbmonitor
-- Schema: global
-- Procedure: insert_process_log









create proc [Global].[insert_process_log]  (
											@ps_data_in [global].[type_process_log] READONLY
											,@ps_process_name varchar(75)
											,@ps_process_id int
											,@ps_debug bit = 0
											)

as

Insert Global.process_log (
							[server_alias]
							,[procedure_name]
							,[process_name]
							,[process_step]
							,[sqlcmd]
							,[error_description]
							,[database_name]
							,[is_debug_on]
							,[process_id]
							,[date_added]
						)
SELECT 				[server_alias] 
					,[procedure_name] 
					,@ps_process_name
					,[process_step]
					,[sqlcmd] 
					,[error_description] 
					,[database_name] 
					,@ps_debug
					,@ps_process_id
					,[date_added]
			FROM @ps_data_in


