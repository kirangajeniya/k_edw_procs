
CREATE VIEW [fineos].[vLMTaskCaseReport] AS SELECT TASKID = CONVERT
  (
    VARCHAR(20),
    dept_tasks.taskid
  )
  ,
  dept_tasks.tasktypename AS TASKTYPENAME,
  TASKSTATUS =
  (SELECT Name FROM TODomainInstance WHERE C = 101 AND I = dept_tasks.status AND RETIRED = 0
  )
  ,
  dept_tasks.status AS TASKSTATUS_ENUM,
  users.name        AS USERNAME,
  CREATIONDATE_STRING = CONVERT
  (
    VARCHAR(20),
    dept_tasks.creationdate,
    103
  )
  ,
  TARGETDATE = CONVERT
  (
    VARCHAR(20),
    dept_tasks.targetdate,
    120
  )
  ,
  TARGETDATE_STRING = CONVERT
  (
    VARCHAR(20),
    dept_tasks.targetdate,
    103
  )
  ,
  CLOSEDDATE_STRING = CONVERT(VARCHAR(20), dept_tasks.closeddate, 103),
  dept_tasks.worktypetableid,
  dept_tasks.worktypeid,
  dept_tasks.usertableid,
  dept_tasks.userid,
  dept_tasks.closeddate,
  dept_tasks.creationdate,
  dept_tasks.exceededworktime,
  dept_tasks.NAME AS LatestAssignedDepartmentForTask,
  TaskResultingFromCase.ResultingFromCase,
  role.name AS 'HandlerRole',
  LatestAssignedDateForTask = (select max(changedate) from [fineos].TOCTransferActivityChange  where C_OCACTVTY_Changes = 11554 and I_OCACTVTY_Changes = dept_tasks.taskid)
FROM [fineos].vosuser users
RIGHT OUTER JOIN
  (SELECT tasks.taskid,
      tasks.tasktableid,
      tasks.departmenttableid,
      tasks.departmentid,
      tasks.roletableid,
      tasks.roleid,
      tasks.usertableid,
      tasks.userid,
      tasks.worktypetableid,
      tasks.worktypeid,
      tasks.calculatedsla,
      tasks.creationdate,
      tasks.closeddate,
      tasks.exceededworktime,
      tasks.onholduntildate,
      tasks.startdate,
      tasks.status,
      tasks.subjectreference,
      tasks.targetdate,
      tasks.tasktypename,
      tasks.hourstocomplete,
      tasks.parentActivity,
      dept.NAME
    FROM [fineos].VOSGROUP dept
    JOIN
      (SELECT t.i taskid,
        t.c tasktableid,
        t.c_indepartmen departmenttableid,
        t.i_indepartmen departmentid,
        t.c_ocrole_activities roletableid,
        t.i_ocrole_activities roleid,
        t.c_osuser_pwf usertableid,
        t.i_osuser_pwf userid,
        t.c_octaskty_tasks worktypetableid,
        t.i_octaskty_tasks worktypeid,
        t.calculatedsla calculatedsla,
        t.creationdate creationdate,
        t.dateclosed closeddate,
        t.exceededworkt exceededworktime,
        t.onholduntil onholduntildate,
        t.startdate startdate,
        t.status status,
        t.subjectrefere subjectreference,
        t.targetdate targetdate,
        tt.name tasktypename,
        tt.hourstocomple hourstocomplete,
        t.I_OCACTVTY_ChildActiviti parentActivity
      FROM [fineos].toctask t,
       [fineos].toctasktype tt
      WHERE (tt.isprompt    IS NULL
      OR tt.isprompt         = 0)
      AND (tt.requiresstart IS NULL
      OR tt.requiresstart    = 0)
      AND tt.i               = t.i_octaskty_tasks
      AND tt.c               = t.c_octaskty_tasks
      ) tasks
    ON tasks.departmentid       = dept.i
    AND tasks.departmenttableid = dept.c
  )
  dept_tasks ON dept_tasks.userid = users.i
AND dept_tasks.usertableid        = users.c
LEFT OUTER JOIN
  (SELECT TOCTask.I,
      TaskParentProcess.I_OCCASE_ResultingFrom ResultingFromCase
    FROM TOCTask
    JOIN TOCProcessInstance TaskParentProcess
    ON (TOCTask.I_OCACTVTY_ChildActiviti = TaskParentProcess.I)
    WHERE TaskParentProcess.I_OCCASE_ResultingFrom IS NOT NULL
    UNION ALL
    SELECT TOCTask.I,
      ProcessParentProcess.I_OCCASE_ResultingFrom ResultingFromCase
    FROM [fineos].TOCTask
    JOIN [fineos].TOCProcessInstance TaskParentProcess
    ON (TOCTask.I_OCACTVTY_ChildActiviti = TaskParentProcess.I)
    JOIN TOCProcessInstance ProcessParentProcess
    ON (TaskParentProcess.I_OCACTVTY_ChildActiviti = ProcessParentProcess.I)
    WHERE TaskParentProcess.I_OCCASE_ResultingFrom  IS NULL
    AND ProcessParentProcess.I_OCCASE_ResultingFrom IS NOT NULL
  )
  TaskResultingFromCase ON (TaskResultingFromCase.I = dept_tasks.taskid)
 LEFT OUTER JOIN [fineos].tocrole role ON
	role.I = dept_tasks.roleid
  ;
  


