for i in {1..5}; do
	username="testuser$i"
	useradd $username
	echo "用户 ${username} 创建成功"
done