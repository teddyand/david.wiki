#require 'bundler/setup'
require 'sinatra'
require 'gollum-lib'
require 'tempfile'
require 'zip'
require 'rugged'

def index(message=nil)
	response = File.read(File.join('.','index.html'))
	response.gsub!("<!--message-->\n","<h2>Received and unpacked #{message}</h2>") if message
		response
end
wiki = Gollum::Wiki.new(".")
get '/' do
	index()
end

post '/unpack' do
	@repo =Rugged::Repository.new('.')
	@index = Rugged::Index.new

	zip = params[:zip][:tempfile]
	Zip::File.open(zip){ |zipfile| 
	  zipfile.each do |f|
	  	contents = zipfile.read(f.name)
		filename = f.name.split(File::SEPARATOR).pop
		if contents and filename and filename =~/(png|jp?g|gif)$/i
			#puts "Writing out: #{contents}"
			write_file_to_repo contents,filename #写文件
		end			
	   end

	   build_commit() #为新添加的文件构建提交
	}
	index(params[:zip][:filename])
end

def get_credentials
	cont = File.read File.join("/home/david/",".gitconfig")
	@name = $1 if cont =~/name = (.+)$/
	@email = $1 if cont =~/email = (.+)$/
	puts "Wirte out:#{@name}"
	puts "Wirte out:#{@email}"
	puts "#{cont}"	
end

def build_commit
	get_credentials()
	options = {}
	options[:tree] = @index.write_tree(@repo)
	options[:author] = {:email => @email, :name => @name, :time =>Time.now}
	options[:committer] = {:email => @email, :name => @name, :time =>Time.now}
	options[:message] ||= "Adding new images"
	options[:parents]= @repo.empty? ? [] : [@repo.head.target].compact
	options[:update_ref]='HEAD'
	#puts "hello #{options}"
	puts "hello #{@repo}"

	Rugged::Commit.create(@repo,options)

end

def write_file_to_repo(contents,filename)
	oid = @repo.write(contents,:blob)
	@index.add(:path=>filename,:oid=>oid,:mode=>0100644)
end
